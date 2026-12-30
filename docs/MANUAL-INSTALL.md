# Manual Install & Boot Guide (From Source)

English | [简体中文](MANUAL-INSTALL.zh-CN.md)

This guide is for developers comfortable with Linux bring-up. It walks through building mainline Linux `7.3.11` from this repository, extracting firmware from your own **Lenovo Legion Y700 (2023 / `TB320FC` / `asphalt`)**, assembling a minimal ARM64 Ubuntu 26.04 (`resolute`) rootfs, and booting it on the inactive slot.

> [!CAUTION]
> Repartitioning UFS storage and flashing boot partitions can wipe Android data or prevent booting. Complete Step 0 backups before touching any partition.

---

## Prerequisites

- **Build host** (building the kernel does not require an unlocked tablet): x86_64 or ARM64 Linux with `git`, `curl`, `xz-utils`, `make`, `bc`, `bison`, `flex`, `libssl-dev`, `libelf-dev`, `gcc-aarch64-linux-gnu`.
- **Rootfs & flashing tools**: `debootstrap`, `qemu-user-static` (for x86_64 cross-chroot), Header v4-capable `mkbootimg` / `unpack_bootimg`, `adb`, `fastboot`.
- **Tablet**: unlocked bootloader (`fastboot getvar unlocked` → `yes`), charge `≥ 50%` (Fastboot voltage `≥ 3.85 V`), and a reliable cable on a rear USB port. You can also run a read-only local check in the browser first: [tool.codecodev.com/adb/#preflight](https://tool.codecodev.com/adb/?lang=en&from=gh_docs#preflight).

---

## Step 0 — Mandatory Backups

1. **Back up Android personal files**: Android `userdata` uses File-Based Encryption (FBE); recreating partitions to make room for Linux requires formatting `userdata` on next Android boot.
2. **Back up GPT and factory partitions off the tablet** (via rooted Android shell, custom recovery, or EDL/9008):
   - Primary & backup GPT of `/dev/block/sda` (note your actual `userdata` partition number and start sector)
   - `boot_a`, `boot_b`, `vendor_boot_a`, `vendor_boot_b`, `vbmeta_a`, `vbmeta_b`, `dtbo_a`, `dtbo_b`
   - **`persist`**: stores your tablet's per-unit CS35L45A speaker factory impedance calibration, which cannot be replaced from another device
3. **Disable Android automatic OTA updates**: if Linux lives in slot B, Android A/B OTA updates write to the inactive slot and will overwrite your Linux boot images.

---

## Step 1 — Build Kernel, DTB & Modules

```bash
git clone https://github.com/Lik-Msj/y700-2023-mainline-linux.git
cd y700-2023-mainline-linux
./scripts/build-kernel.sh
```

The script fetches `linux-7.3.11.tar.xz` from kernel.org, verifies its SHA-256, applies `patches/kernel/series`, configures from `configs/y700-asphalt.defconfig`, and writes artifacts to `out/`:

- `out/Image` — uncompressed ARM64 kernel
- `out/sm8475-lenovo-asphalt.dtb` — compiled device tree
- `out/kernel.config` — actual `.config` used for the build
- `out/modules/lib/modules/<KREL>/` — stripped kernel modules (check `<KREL>` from this folder name)
- `out/SHA256SUMS.txt` — checksums for `Image`, DTB, and `kernel.config` (excludes modules tree)

If you prefer to skip cross-compiling locally, prebuilt open-source kernel and module archives are also attached to [GitHub Releases](https://github.com/Lik-Msj/y700-2023-mainline-linux/releases) (you still need to extract your own tablet's vendor firmware in Step 2 below).

---

## Step 2 — Extract Proprietary Firmware from Your Tablet

No Qualcomm or Lenovo firmware blobs are distributed here. Copy them locally from your tablet's stock partitions (`vendor`, `modem` / `firmware_mnt`, `persist`) into `/lib/firmware/` inside your Linux rootfs. Exact stock locations can vary slightly across ROM versions.

| Target Path in Linux Rootfs (`/lib/firmware/...`) | Purpose | Typical Stock Source |
|---|---|---|
| `qcom/sm8475/lenovo/tb320fc/a730_zap.mdt` (+ `.b*`)<br>`qcom/a730_sqe.fw`, `qcom/gmu_gen70000.bin` | Adreno 730 GPU ZAP, SQE & GMU firmware | `/vendor/firmware_mnt/image/a730_zap.*` + `/vendor/firmware/{a730_sqe.fw,gmu_gen70000.bin}` |
| `qcom/sm8475/lenovo/tb320fc/vpu20_4v.mbn` | Iris VPU20 video encode & decode firmware | `/vendor/firmware/vpu20_4v.mbn` |
| `qcom/sm8475/lenovo/tb320fc/adsp.mdt` (+ `.b*`, `adsp*.jsn`, `battmgr.jsn`) | Audio / charging GLINK DSP | `/vendor/firmware_mnt/image/adsp*`, `battmgr*` |
| `qcom/sm8475/lenovo/tb320fc/cdsp.mdt` (+ `.b*`, `cdsp*.jsn`) | Compute DSP (FastRPC) | `/vendor/firmware_mnt/image/cdsp*` |
| `qcom/sm8475/lenovo/tb320fc/slpi.mdt` (+ `.b*`, `slpi*.jsn`) | Sensor Low Power Island (IMU, ALS, Hall) | `/vendor/firmware_mnt/image/slpi*` |
| `novatek/lenovo-tb320fc.bin` | NT36523N touch & stylus firmware | `/vendor/firmware/novatek_ts_fw.bin` (rename or symlink) |
| `cirrus/cs35l45-dsp1-spk-prot-spk1-cs35l45.{wmfw,bin}`<br>`cirrus/cs35l45-dsp1-spk-prot-spk2-cs35l45.{wmfw,bin}` | Dual CS35L45A amp firmware | `/vendor/firmware/cs35l45*` + per-unit `persist` cal |
| `ath11k/WCN6855/hw2.1/` | Wi-Fi 6E firmware (`amss.bin`, `m3.bin`, `regdb.bin`, `board-2.bin`) | Upstream `linux-firmware` NFA765_IOE + local `bdwlang.elf` (see note below) |
| `qca/` | Bluetooth 5.3 firmware (`hpbtfw21.tlv`, `hpnv21g.bin`) | Stock `bluetooth` partition (`image/`); also symlink `wcnhpbtfw21.tlv` and `wcnhpnv21g.bin` |

Additional notes for Step 2:
- **WCN6855 Wi-Fi 6E firmware pairing**: place upstream `linux-firmware` **`ath11k/WCN6855/hw2.0/nfa765/{amss.bin,m3.bin}`** and `hw2.0/regdb.bin` into `ath11k/WCN6855/hw2.1/`. Do **not** copy Android `cnss2` `qca6490/amss.bin` (hits MHI power-up `-110`) or generic LITE `hw2.0/{amss,m3}.bin` (crashes with `MHI_CB_EE_RDDM` when paired with TB320FC's BDF). Wrap your tablet's own `modem/image/qca6490/bdwlang.elf` (or `bdwlan.elf`) into `ath11k/WCN6855/hw2.1/board-2.bin` with `QCA-ATH11K-BOARD` entries matching both **`qmi-chip-id=18`** and **`qmi-chip-id=2`** (different TB320FC hardware batches), and keep a copy as raw `board.bin` fallback.
- **Hexagon FastRPC / SLPI sensor data**: copy the `dsp` partition contents, `/vendor/etc/acdbdata`, `/vendor/etc/sensors` (ensure `sns_reg.conf` exists alongside `sns_reg_config`), and `persist/sensors/registry` into `/var/lib/hexagonrpc/{dsp,acdb,sensors,sensors/state}` (with `sensors/registry -> state`, `socinfo -> /sys/devices/soc0`, and `sensors/state` writable by `fastrpc:fastrpc`).
- Basic dual AW86927 8V SRAM waveforms are driven directly by patch `0004`; no external waveform `.bin` is required.

---

## Step 3 — Assemble Minimal ARM64 Ubuntu 26.04 Rootfs

### 3.1 Bootstrap Base Rootfs

Mount your target ext4 partition or image directory at `/mnt/y700-root` and run:

```bash
# On an ARM64 host, or an x86_64 host with binfmt/qemu-user-static configured:
sudo debootstrap --arch=arm64 resolute /mnt/y700-root http://ports.ubuntu.com/ubuntu-ports/
```

(Without automatic binfmt on x86_64, use `debootstrap --foreign` + `qemu-aarch64-static` two-stage bootstrap.)

Copy compiled modules and extracted firmware into the rootfs:

```bash
sudo cp -a out/modules/lib/modules/* /mnt/y700-root/lib/modules/
# Copy your locally extracted firmware tree into /mnt/y700-root/lib/firmware/
```

### 3.2 Install Qualcomm Services & Desktop Stack (Inside `chroot`)

Bind-mount `/dev`, `/proc`, `/sys` and chroot (or use `systemd-nspawn`):

1. Install networking, Qualcomm peripheral daemons, Mesa, and a Wayland desktop:
   - `linux-firmware`, `initramfs-tools`, `systemd-timesyncd`, `network-manager`, `bluez`, `wpasupplicant`
   - Qualcomm services: `qrtr-tools`, `protection-domain-mapper` (`pd-mapper`), `rmtfs`, `tqftpserv`
   - Mesa graphics: `mesa-vulkan-drivers`, `libgl1-mesa-dri` (note: Iris VPU20 VA-API comes from `qcom-va-driver` / `libva-v4l2`, not standard `mesa-va-drivers`)
   - Desktop: e.g. `gnome-core` or `ubuntu-desktop-minimal`
2. Add `PARTLABEL=ubuntu` to `/etc/fstab` (`ext4,noatime`), and configure user, hostname, locale, and SSH.
3. Build the initramfs for `<KREL>`:
   ```bash
   update-initramfs -c -k <KREL>
   ```
   With `configs/y700-asphalt.defconfig`, `ufs-qcom` and `ext4` are already built-in (`=y`).

### 3.3 Build the 9 Upstream Userspace Patches (7 Projects)

The system boots without these patches, though the corresponding features below will be missing or degraded. Fetch and build whichever ones you need (see [patches/userspace/README.md](../patches/userspace/README.md)):

| Patch | Upstream Project | Purpose |
|---|---|---|
| `0001` | PipeWire | Dynamic 4-way camera orientation matching display rotation |
| `0002` | `iio-sensor-proxy` `3.9` | Fix SSC probe race before D-Bus name registration (included in `0009`) |
| `0003` | `iio-sensor-proxy` `3.9` | 500 ms orientation debounce for smooth auto-rotation (included in `0009`) |
| `0004` | Linaro `audioreach-topology` | USB-C DisplayPort audio topology (requires matching ALSA UCM2, not bundled here) |
| `0005` | `libcamera` 0.7.0 | Triple-sensor support and GPU SoftISP AWB/CCM/AGC tuning |
| `0006` | `qcom-va-driver` (`libva-v4l2`) | Coherent big-core surface copy and bitstream fast-path for 4K60/8K30 browser VA-API |
| `0007` | MangoHud `v0.8.4` | Adreno `msm_dpu` fdinfo/devfreq telemetry, SM8475 thermal hwmon, and `qcom-battmgr-bat` battery stats |
| `0008` | `tb322fc-archlinux` (`tb322fc-hall-lid`) | `SW_TABLET_MODE=1` for auto-rotation with mice/keyboards attached, plus 250 ms Hall debounce across `s2idle` resume |
| `0009` | `iio-sensor-proxy` `3.9` | Cumulative patch over vanilla `3.9` (includes `0002` + `0003`): eliminates empty compass D-Bus spam, fixes `GList` leak, and adds `MAX(1.0 lux, 2.5%)` ALS deadband |

### 3.4 Recommended Runtime Config

- **WCN6855 PCIe ASPM**: create `/etc/udev/rules.d/99-y700-ath11k-aspm.rules` to disable L1.1/L1.2 substates and stop AER correctable log spam:
  ```udev
  ACTION=="add|change", SUBSYSTEM=="pci", ATTR{vendor}=="0x17cb", ATTR{device}=="0x1103", \
    ATTR{link/l1_1_aspm}="0", ATTR{link/l1_2_aspm}="0", \
    ATTR{link/l1_1_pcipm}="0", ATTR{link/l1_2_pcipm}="0"
  ```
- **Per-unit Wi-Fi MAC & Bluetooth `HCI_UNCONFIGURED` (`00:00:00:00:5A:AD`)**:
  - Lenovo ABL passes this unit's factory Wi-Fi MAC on `/proc/cmdline` as `qca_cld3_qca6490.wifiaddr=<MAC>`. Apply it to the `ath11k_pci` network interface at boot (`ip link set dev <iface> address <MAC>`).
  - WCN6855 Bluetooth boots in `HCI_UNCONFIGURED` state with placeholder address `00:00:00:00:5A:AD`, where `btmgmt --index 0 info` returns `Invalid Index`. Wait for `/sys/class/bluetooth/hci0` and readiness via `btmgmt --index 0 config`, then provision a unique public address (e.g. factory Wi-Fi MAC `+ 1`, or hashed from `/etc/machine-id`) before `bluetooth.service` starts:
    ```bash
    btmgmt --index 0 power off
    btmgmt --index 0 public-addr <UNIQUE_BD_ADDR>
    btmgmt --index 0 power on
    ```
- **DMA-BUF permissions & CAMSS media reset for PipeWire / `libcamera` GPU SoftISP**:
  - Create `/etc/udev/rules.d/60-y700-dmabuf.rules` so non-root camera pipelines using patch `0005` can allocate DMA-BUF buffers:
    ```udev
    KERNEL=="udmabuf", GROUP="video", MODE="0660", TAG+="uaccess"
    SUBSYSTEM=="dma_heap", KERNEL=="system", GROUP="video", MODE="0660", TAG+="uaccess"
    ```
  - Add a PipeWire user drop-in `/etc/systemd/user/pipewire.service.d/10-y700-camss-reset.conf` with `ExecStartPre=-/usr/bin/media-ctl -d /dev/media0 -r` so stale CAMSS media links are cleared before PipeWire probes cameras.
- **VA-API driver selection & boot modules**:
  - Set `LIBVA_DRIVER_NAME=msm` in `/etc/environment` so `mpv`, Chromium/Brave, and `ffmpeg` select `qcom-va-driver` (`qcom_drv_video.so`).
  - Add `qcom_stats` and `typec_displayport` under `/etc/modules-load.d/` so `/sys/kernel/debug/qcom_stats/*` sleep residency counters and Port 0 USB-C DisplayPort Alt-Mode hotplug are available automatically at boot.
- **SLPI sensors & mount matrix** (`/etc/udev/rules.d/81-y700-sensors.rules`): binds `iio-sensor-proxy` to `fastrpc-sdsp` with the proper Android-to-Linux axis inversion (GNOME Mutter already applies the 90° panel rotation from DT):
  ```udev
  SUBSYSTEM=="misc", KERNEL=="fastrpc-sdsp", ENV{IIO_SENSOR_PROXY_TYPE}="ssc-accel ssc-light ssc-compass ssc-proximity", TAG+="systemd", ENV{SYSTEMD_WANTS}+="hexagonrpcd.service iio-sensor-proxy.service"
  SUBSYSTEM=="misc", KERNEL=="fastrpc-sdsp", ENV{ACCEL_MOUNT_MATRIX}="-1, 0, 0; 0, -1, 0; 0, 0, 1"
  ```
  If a cold boot hits a race where SLPI initializes before `hexagonrpcd` attaches to `/dev/fastrpc-sdsp` (missing accelerometer/light output in `ssccli`), stop `iio-sensor-proxy` and `hexagonrpcd`, cycle the `slpi` remoteproc (`stop` → `start`), and restart `hexagonrpcd` and `iio-sensor-proxy`.
- **Dual AW86927 haptics sysfs access** (`/etc/udev/rules.d/65-y700-haptics.rules`): pairs with kernel patch `0004` to create stable left/right symlinks and grant `input` group access to `play_wave`, `rtp_fw`, `rtp_raw`, and `gain`.
- **Deep sleep (`s2idle`) & UFS power level**: set `MemorySleepMode=s2idle` in `/etc/systemd/sleep.conf.d/10-y700-s2idle.conf`, enable UFS suspend power-down (`ACTION=="add|change", SUBSYSTEM=="platform", KERNEL=="1d84000.ufshc", ATTR{spm_lvl}="5"`), and disable spurious wakeups (`qcom-battmgr-bat`, `qcom-battmgr-wls`, `2400000.remoteproc`, `3000000.remoteproc`, `32300000.remoteproc`, `mhi0`) so `s2idle` reaches AOP deep sleep.
- **Adreno 730 & `TU_DEBUG=flushall`**: on Linux `7.3.11` + `patches/kernel/0009` + Mesa `26.2.4`, I no longer set global `TU_DEBUG=flushall`. If an older Mesa build shows GTK4 text glitches, apply it per-process first.
- **Writable RTC**: keep `systemd-timesyncd` enabled; once synced over the network, the 4-byte offset persists in `pmk8350_sdam_2@0x74` across offline cold reboots.

---

## Step 4 — Partition UFS & Pack the Three Boot Images

### 4.1 Create `PARTLABEL=ubuntu`

Only after verifying Step 0 backups, from recovery or a Linux maintenance shell:

1. Inspect `/dev/block/sda` with `gdisk` / `parted` to confirm your actual `userdata` partition number, start sector, and attributes (commonly `sda15`).
2. Recreate `userdata` at a smaller size (keeping the exact start sector and attributes) and create a new `ext4` partition in the freed space with GPT name **`ubuntu`** (`PARTLABEL=ubuntu`). Note: this recreates `userdata`, so Android will require formatting data on next boot.
3. Copy your assembled rootfs into it: `rsync -aHAX --numeric-ids /mnt/y700-root/ /mnt/ubuntu-part/`.

### 4.2 Pack `boot_b`, `vendor_boot_b`, and `dtbo_b`

TB320FC's ABL uses **Android Boot Header v4**:

- `boot` holds the kernel and generic initramfs;
- **`vendor_boot` supplies the DTB, kernel command line (`--vendor_cmdline`), and bootconfig**;
- stock `dtbo` contains a Gunyah HypOverlay that hangs mainline Linux if left in place.

Flashing only a single `boot.img` with an appended `Image.gz-dtb` will hang on the boot logo. Below assumes **stock Android stays untouched in slot A while Linux uses slot B**.

First unpack your backed-up `vendor_boot_b.img` to confirm page size and load addresses (on my `TB320FC`: `pagesize=4096`, `base=0x00000000`, `kernel_offset=0x00008000`, `ramdisk_offset=0x01000000`, `tags_offset=0x00000100`, `dtb_offset=0x01f00000`):

```bash
unpack_bootimg --boot_img backup/vendor_boot_b.img --out out/stock-vb --format=mkbootimg
```

Then pack all three images:

```bash
KREL="$(ls out/modules/lib/modules | head -n 1)"
INITRD="/mnt/y700-root/boot/initrd.img-${KREL}"

# Empty vendor ramdisk + minimal bootconfig
mkdir -p out/vempty
(cd out/vempty && echo -n "" | cpio -o -H newc 2>/dev/null | gzip -6 > ../empty_vendor_ramdisk.gz)
printf "y700.linux=1\n" > out/vendor_bootconfig.txt

CMDLINE="bootconfig root=PARTLABEL=ubuntu rw rootwait console=tty0 fbcon=rotate:1 loglevel=4 clk_ignore_unused pd_ignore_unused"

mkbootimg \
  --header_version 4 \
  --kernel out/Image \
  --ramdisk "$INITRD" \
  --os_version 13.0.0 \
  --os_patch_level 2025-02 \
  --cmdline "" \
  --out out/boot_b.img \
  --pagesize 4096 \
  --base 0x00000000 \
  --kernel_offset 0x00008000 \
  --ramdisk_offset 0x01000000 \
  --tags_offset 0x00000100 \
  --dtb out/sm8475-lenovo-asphalt.dtb \
  --dtb_offset 0x01f00000 \
  --vendor_cmdline "$CMDLINE" \
  --vendor_ramdisk out/empty_vendor_ramdisk.gz \
  --vendor_bootconfig out/vendor_bootconfig.txt \
  --vendor_boot out/vendor_boot_b.img

# 4 KiB all-zero dtbo_b to bypass stock Gunyah HypOverlay
dd if=/dev/zero of=out/dtbo_b.img bs=4096 count=1 status=none
```

Notes:
- Lenovo ABL enforces roughly a **48.9 MiB** limit on `boot`. If a full distro `initrd.img` pushes `out/boot_b.img` near or above 48 MiB, either pass `gzip -9 -c out/Image > out/Image.gz` to `--kernel` or shrink the initramfs (`MODULES=dep` or a minimal busybox initramfs).
- Run `unpack_bootimg` on both `out/boot_b.img` and `out/vendor_boot_b.img` before flashing to confirm the DTB, cmdline, and image sizes match what you expect.

### 4.3 Flash Slot B & Boot

Under Header v4, a bare `fastboot boot` still pulls `vendor_boot` and `dtbo` from the active Android slot, so it cannot test this three-image setup. Keep Android intact on slot A and flash slot B only:

```bash
fastboot getvar current-slot   # Confirm Android is on slot a; invert slot names if on b
fastboot getvar unlocked       # Must be yes

fastboot flash boot_b        out/boot_b.img
fastboot flash vendor_boot_b out/vendor_boot_b.img
fastboot flash dtbo_b        out/dtbo_b.img
```

Only switch slots after all three `flash` commands report `OKAY`:

```bash
fastboot set_active b
fastboot reboot
```

### 4.4 Switching Back & Recovery

Hold **Power + Volume Down** to enter Fastboot:

- **Boot back into slot A Android**:
  ```bash
  fastboot set_active a
  fastboot reboot
  ```
- **Restore stock images to slot B**:
  ```bash
  fastboot flash boot_b        backup/boot_b.img
  fastboot flash vendor_boot_b backup/vendor_boot_b.img
  fastboot flash dtbo_b        backup/dtbo_b.img
  ```
- Switching slots does not revert GPT partition changes or a wiped Android `userdata`.

---

The separate desktop setup I daily-drive (control center, Quick Settings tiles, background daemons) is not included in this repository; demos and notes are at [codecodev.com/en/y700-ubuntu/](https://codecodev.com/en/y700-ubuntu/?from=gh_docs), free ColorOS 17 ROM packages live at [tb320fc.rom.codecodev.com](https://tb320fc.rom.codecodev.com/?from=gh_docs), and the unified WebUSB multi-OS flasher is at [tool.codecodev.com/y700-flash/](https://tool.codecodev.com/y700-flash/?lang=en&from=gh_docs).
