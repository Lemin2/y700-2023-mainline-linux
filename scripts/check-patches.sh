#!/usr/bin/env bash
# Validate kernel patch series hygiene, repository cleanliness, and (optionally)
# clean application + DTS synchronization against a vanilla Linux 7.3.11 tree.
#
# Usage:
#   ./scripts/check-patches.sh                         # Static checks only
#   ./scripts/check-patches.sh <linux-7.3.11-tree>     # Static checks + apply + DTS sync
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PATCH_DIR="$REPO_ROOT/patches/kernel"
SERIES="$PATCH_DIR/series"
REF_DTS="$REPO_ROOT/arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt.dts"
KDIR="${1:-}"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[[ -f "$SERIES" ]] || fail "missing series file: $SERIES"
[[ -f "$REF_DTS" ]] || fail "missing reference DTS: $REF_DTS"

echo "==> Checking shell script syntax..."
for sh in "$REPO_ROOT"/scripts/*.sh; do
  bash -n "$sh"
done
if command -v shellcheck >/dev/null 2>&1; then
  echo "==> Running shellcheck on scripts/*.sh..."
  shellcheck "$REPO_ROOT"/scripts/*.sh
fi

echo "==> Checking patches/kernel/series integrity and patch hygiene..."
declare -A in_series=()
patch_count=0

while IFS= read -r patch || [[ -n "$patch" ]]; do
  [[ -z "$patch" || "$patch" == \#* ]] && continue
  patch_path="$PATCH_DIR/$patch"
  [[ -f "$patch_path" ]] || fail "series entry missing on disk: $patch"
  in_series["$patch"]=1
  patch_count=$((patch_count + 1))

  # Require email patch headers (From: and Subject:) before the diff starts
  header="$(awk '/^diff --git /{exit} NR<=20{print}' "$patch_path")"
  grep -q '^From: ' <<<"$header" || fail "$patch: missing 'From:' patch header"
  grep -q '^Subject: ' <<<"$header" || fail "$patch: missing 'Subject:' patch header"

  # Disallow executable mode (100755) on kernel source / DT / Kconfig / Makefile files
  bad_modes="$(awk '
    /^diff --git / { file = $4; sub(/^b\//, "", file); next }
    /^new file mode 100755$/ {
      if (file ~ /\.(c|h|dts|dtsi|yaml|yml|rst|txt)$/ || file ~ /(^|\/)(Kconfig|Makefile)/) {
        print file
      }
    }
  ' "$patch_path")"
  if [[ -n "$bad_modes" ]]; then
    fail "$patch: executable mode 100755 on kernel source file(s): $bad_modes"
  fi

  # Keep board DTS consolidated in 0001-*.patch
  if [[ "$patch" != 0001-* ]] && grep -q '^diff --git .*arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt\.dts ' "$patch_path"; then
    fail "$patch: board DTS changes must live in 0001-*.patch, not $patch"
  fi
done < "$SERIES"

[[ "$patch_count" -gt 0 ]] || fail "patches/kernel/series is empty"

# Ensure no stray/unlisted .patch files exist in patches/kernel/
for f in "$PATCH_DIR"/*.patch; do
  base="$(basename "$f")"
  [[ -n "${in_series[$base]:-}" ]] || fail "unlisted patch file in patches/kernel/: $base"
done

echo "==> Checking patches/userspace/ integrity and documentation index..."
USERSPACE_DIR="$REPO_ROOT/patches/userspace"
USERSPACE_README="$USERSPACE_DIR/README.md"
[[ -f "$USERSPACE_README" ]] || fail "missing userspace patch index: $USERSPACE_README"
userspace_count=0
for f in "$USERSPACE_DIR"/*.patch; do
  base="$(basename "$f")"
  [[ -s "$f" ]] || fail "empty userspace patch: $base"
  grep -q '^--- ' "$f" || fail "$base: missing unified diff header ('--- ')"
  grep -q '^+++ ' "$f" || fail "$base: missing unified diff header ('+++ ')"
  grep -qF "$base" "$USERSPACE_README" || fail "$base: not documented in patches/userspace/README.md"
  userspace_count=$((userspace_count + 1))
done
[[ "$userspace_count" -gt 0 ]] || fail "no userspace patches found in $USERSPACE_DIR"

echo "==> Checking repository for forbidden firmware blobs or secrets..."
if git -C "$REPO_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  bad_files="$(git -C "$REPO_ROOT" ls-files | grep -iE '(^|/)\.env($|\.)|\.(bin|mbn|mdt|wmfw|tlv|key|pem)$|\.private\.' | grep -vE '(^|/)\.env\.example$' || true)"
  if [[ -n "$bad_files" ]]; then
    fail "forbidden binary/secret file(s) tracked in git:"$'\n'"$bad_files"
  fi
fi

if [[ -n "$KDIR" ]]; then
  [[ -d "$KDIR" ]] || fail "kernel directory not found: $KDIR"
  echo "==> Applying patch series to $KDIR..."
  "$REPO_ROOT/scripts/apply-patches.sh" "$KDIR"

  echo "==> Verifying reference DTS matches patched kernel DTS..."
  diff -u "$REF_DTS" "$KDIR/arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt.dts" \
    || fail "arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt.dts is out of sync with patches/kernel/0001"
fi

echo "All patch and repository checks passed ($patch_count kernel patches, $userspace_count userspace patches)."
