# Licensing, Attribution & Corresponding Source

English | [简体中文](LICENSING.zh-CN.md)

## 1. Open-Source Components in This Repository

All source files, patches, configs, and scripts in this repository are distributed under their respective open-source licenses with original upstream and vendor `Copyright` notices and `SPDX-License-Identifier` headers preserved. Refer to individual source files when in doubt.

| Path / Component | License | Notes |
|---|---|---|
| `arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt.dts` | `GPL-2.0-only` | Linux kernel device tree (see [LICENSE](LICENSE)) |
| `patches/kernel/*` | `GPL-2.0` (plus per-file SPDX dual licenses where marked) | 11 subsystem kernel patches against vanilla Linux `7.3.11` (`0001`–`0011`), including ported Linux kernel drivers with original copyright notices preserved |
| `configs/y700-asphalt.defconfig`, `configs/y700-asphalt.fragment` | `GPL-2.0` | Kernel defconfig and Kconfig fragment |
| `scripts/apply-patches.sh`, `scripts/build-kernel.sh`, `scripts/check-patches.sh` | `GPL-2.0` | Patch helper, hygiene check, and cross-build scripts |
| `patches/userspace/0001-pipewire-*` | `MIT` | Upstream PipeWire license |
| `patches/userspace/0002-*`, `0003-*`, `0009-*` | `GPL-3.0` | Upstream `iio-sensor-proxy` (`3.9`) license (`0009` is cumulative over `3.9` and includes `0002` + `0003`) |
| `patches/userspace/0004-audioreach-*` | `BSD-3-Clause` | Upstream Linaro `audioreach-topology` license |
| `patches/userspace/0005-libcamera-*` | `LGPL-2.1-or-later` | Upstream `libcamera` (`0.7.0`) license |
| `patches/userspace/0006-libva-v4l2-*` | `MIT` | Upstream `qcom-va-driver` (`libva-v4l2`) license |
| `patches/userspace/0007-mangohud-*` | `MIT` | Upstream MangoHud (`v0.8.4`) license |
| `patches/userspace/0008-tb322fc-hall-lid-*` | `GPL-3.0-or-later` | Upstream `tb322fc-archlinux` (`tb322fc-hall-lid.c`) license |

## 2. Corresponding Source for Distributed Open-Source Binaries

This section documents the exact corresponding source, versions, configurations, and build instructions for GPL / LGPL open-source binaries included in the external Ubuntu 26.04 ARM64 system images and maintenance boot images hosted on [codecodev.com](https://codecodev.com/en/y700-ubuntu/?from=gh_docs):

### 2.1 Maintenance / Installer Boot Environment (`boot_installer.img.gz` / `vendor_boot_installer.img.gz`)

- **Linux `7.3.11` Kernel (`GPL-2.0`)**: Built from official vanilla `linux-7.3.11.tar.xz` (`kernel.org`) with this repository's [patches/kernel/](patches/kernel/) series (`0001`–`0010` for `7.3.11-asphalt-ubuntu-k25+`; `0011` adds seamless DFPS VFP switching) and [configs/y700-asphalt.defconfig](configs/y700-asphalt.defconfig) via [scripts/build-kernel.sh](scripts/build-kernel.sh) (Ubuntu 26.04 `aarch64-linux-gnu-gcc` `15.2.0`, GNU Binutils `2.46`).
- **BusyBox (`GPL-2.0-only`)**: Unmodified official Ubuntu 26.04 (`resolute`) ARM64 `busybox-static` package **`1:1.38.0-3ubuntu5`** (`BusyBox v1.38.0`; `Built-Using: glibc (= 2.44-1ubuntu2)`). Complete source, Ubuntu `.config`, and build recipes are available via Ubuntu `deb-src` (`apt-get source busybox`) or Launchpad (`https://launchpad.net/ubuntu/+source/busybox/1:1.38.0-3ubuntu5`).
- **Initramfs Filesystem Tools & Runtime Libraries**: Unmodified official Ubuntu 26.04 (`resolute`) ARM64 binaries/libraries:
  - `e2fsprogs` **`1.47.2-3ubuntu4`** (`e2fsck`, `resize2fs`, `libext2fs.so.2`, `libe2p.so.2`, `libcom_err.so.2` — `GPL-2.0` / `LGPL-2.0` / `MIT`; `apt-get source e2fsprogs`)
  - `glibc` **`2.43-2ubuntu2.8`** (`libc.so.6`, `ld-linux-aarch64.so.1` — `LGPL-2.1-or-later`; `apt-get source glibc`)
  - `util-linux` **`2.41.3-3ubuntu2.4`** (`libblkid.so.1`, `libuuid.so.1` — `LGPL-2.1-or-later` / `BSD-3-Clause`; `apt-get source util-linux`)
- **AudioReach Topology (`BSD-3-Clause`)**: Compiled from upstream Linaro `audioreach-topology` with [patches/userspace/0004-audioreach-y700-displayport-audio-topology.patch](patches/userspace/0004-audioreach-y700-displayport-audio-topology.patch).

### 2.2 PIE-Rebuilt `dolphin-emu` (`GPL-2.0-or-later`)

- **Exact Source Version**: Unmodified C/C++ source from Ubuntu 26.04 (`resolute`) source package `dolphin-emu` **`2512+dfsg-3`** (upstream Dolphin `2512`, Git revision `2614969fa80dfeb87d2a4ad3bdaa703237127074`, `https://github.com/dolphin-emu/dolphin`; Ubuntu source package via `apt-get source dolphin-emu` / `https://launchpad.net/ubuntu/+source/dolphin-emu/2512+dfsg-3`).
- **Build Configuration Change**: Rebuilt on Ubuntu 26.04 ARM64 (`GCC 15.2.0`) with PIE enabled in `debian/rules` (`BIND_NOW` + `PIE`) to resolve ARM64 Wayland execution issues:
  ```bash
  apt-get source dolphin-emu
  cd dolphin-emu-2512+dfsg
  sed -i 's/hardening=+all,-pie/hardening=+all/' debian/rules
  DEB_BUILD_OPTIONS="nocheck parallel=6" dpkg-buildpackage -b -uc -us
  ```

### 2.3 `/opt/wine-wow64` — Kron4ek Wine WoW64 (`LGPL-2.1-or-later`)

- **Exact Distributed Build**: Unmodified upstream **Kron4ek Wine-Builds `11.23`** (`wine-11.23-amd64-wow64.tar.xz`), release page: `https://github.com/Kron4ek/Wine-Builds/releases/tag/11.23`.
- **Corresponding Source**: Upstream Wine `11.23` (`https://gitlab.winehq.org/wine/wine/-/tags/wine-11.23` / `https://dl.winehq.org/wine/source/11.x/wine-11.23.tar.xz`) together with Kron4ek's public build scripts and patches (`https://github.com/Kron4ek/Wine-Builds`).

### 2.4 Other Open-Source Userspace Packages

- Patched open-source components (`PipeWire`, `iio-sensor-proxy` `3.9`, Linaro `audioreach-topology`, `libcamera` `0.7.0`, `qcom-va-driver`, `MangoHud` `v0.8.4`, `tb322fc-hall-lid`) correspond directly to the patches in [patches/userspace/](patches/userspace/).
- Unmodified ARM64 `librnnoise_ladspa.so` is built from upstream `werman/noise-suppression-for-voice` (`GPL-3.0-only`, `https://github.com/werman/noise-suppression-for-voice`).
- All unmodified Ubuntu 26.04 (`resolute`) ARM64 APT packages correspond to the official Ubuntu source archives (`ports.ubuntu.com` / `launchpad.net/ubuntu`).

## 3. Proprietary Vendor Firmware & Per-Device Calibration

This repository provides **open-source kernel code, patches, configs, scripts, and documentation only**. Proprietary hardware firmware from Qualcomm, Lenovo, Cirrus Logic, Novatek, or other hardware vendors (Wi-Fi, Bluetooth, ADSP/CDSP/SLPI, GPU ZAP/SQE/GMU, VPU20, touch firmware) and per-unit `persist` speaker factory calibration are **never** redistributed here. Extract them locally from your own tablet's partitions (see [docs/MANUAL-INSTALL.md](docs/MANUAL-INSTALL.md)).

## 4. Software Maintained Outside This Repository & Non-Restriction Notice

The desktop control center, background daemons, multi-OS launcher, and flashing tooling shown on [codecodev.com](https://codecodev.com/en/y700-ubuntu/?from=gh_docs) are maintained separately outside this repository and carry their own release terms where distributed.

Nothing outside this repository adds restrictions to, conditions, or modifies the full rights granted to you under `GPL-2.0`, `GPL-3.0`, `LGPL-2.1`, `BSD`, or `MIT` for any open-source component inside this repository or listed in Section 2.

## 5. Disclaimer

Independent personal project; not affiliated with Lenovo or Qualcomm. All trademarks belong to their respective owners. Software is provided **"AS IS"**, without warranty of any kind.
