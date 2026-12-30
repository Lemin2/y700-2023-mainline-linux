# 许可、归属与对应源码交付说明

[English](LICENSING.md) | 简体中文

## 1. 本仓库内的开源文件

本仓库里的源码、补丁、配置和脚本均按各自开源协议开放，完整保留原作者与上游厂商的 `Copyright` 版权声明及 `SPDX-License-Identifier` 标识；具体许可请以对应源文件为准。

| 路径 / 组件 | 协议 | 说明 |
|---|---|---|
| `arch/arm64/boot/dts/qcom/sm8475-lenovo-asphalt.dts` | `GPL-2.0-only` | Y700 二代 Linux 设备树（见 [LICENSE](LICENSE)） |
| `patches/kernel/*` | `GPL-2.0`（及各文件 SPDX 标注的双许可） | 基于官方 Linux `7.3.11` 的 11 组内核子系统补丁（`0001`–`0011`），含移植驱动并完整保留原版权头 |
| `configs/y700-asphalt.defconfig`、`configs/y700-asphalt.fragment` | `GPL-2.0` | 内核配置文件与特性参考 |
| `scripts/apply-patches.sh`、`scripts/build-kernel.sh`、`scripts/check-patches.sh` | `GPL-2.0` | 补丁合入、规范校验与交叉编译脚本 |
| `patches/userspace/0001-pipewire-*` | `MIT` | 遵循上游 PipeWire 协议 |
| `patches/userspace/0002-*`、`0003-*`、`0009-*` | `GPL-3.0` | 遵循上游 `iio-sensor-proxy`（`3.9`）协议（`0009` 为基于 `3.9` 的累计完整补丁，已含 `0002` + `0003`） |
| `patches/userspace/0004-audioreach-*` | `BSD-3-Clause` | 遵循上游 Linaro `audioreach-topology` 协议 |
| `patches/userspace/0005-libcamera-*` | `LGPL-2.1-or-later` | 遵循上游 `libcamera`（`0.7.0`）协议 |
| `patches/userspace/0006-libva-v4l2-*` | `MIT` | 遵循上游 `qcom-va-driver`（`libva-v4l2`）协议 |
| `patches/userspace/0007-mangohud-*` | `MIT` | 遵循上游 MangoHud（`v0.8.4`）协议 |
| `patches/userspace/0008-tb322fc-hall-lid-*` | `GPL-3.0-or-later` | 遵循上游 `tb322fc-archlinux`（`tb322fc-hall-lid.c`）协议 |

## 2. 已分发开源二进制的对应源码与构建说明

本节列出 [codecodev.com](https://codecodev.com/y700-ubuntu/?from=gh_docs_zh) 发布的外部 Ubuntu 26.04 ARM64 系统镜像及维护引导镜像中，所有 GPL / LGPL 开源二进制精确对应的版本、源码来源与构建配置：

### 2.1 约 19 MB 维护安装环境（`boot_installer.img.gz` / `vendor_boot_installer.img.gz`）

- **Linux `7.3.11` 内核（`GPL-2.0`）**：直接基于 kernel.org 官方 `linux-7.3.11.tar.xz` 源码，按顺序合入本仓 [patches/kernel/](patches/kernel/) 补丁序列（`7.3.11-asphalt-ubuntu-k25+` 对应 `0001`–`0010`；启用 DFPS 无缝刷新率切换的版本含 `0011`），使用本仓 [configs/y700-asphalt.defconfig](configs/y700-asphalt.defconfig) 与构建脚本 [scripts/build-kernel.sh](scripts/build-kernel.sh) 复现编译（Ubuntu 26.04 `aarch64-linux-gnu-gcc` `15.2.0` / GNU Binutils `2.46`）。
- **BusyBox（`GPL-2.0-only`）**：直接取自官方未修改的 Ubuntu 26.04（`resolute`）ARM64 软件包 `busybox-static` **`1:1.38.0-3ubuntu5`**（`BusyBox v1.38.0`，`Built-Using: glibc (= 2.44-1ubuntu2)`）。对应完整源码、Ubuntu `.config` 与构建脚本可通过 Ubuntu `deb-src`（`apt-get source busybox`）或 Launchpad（`https://launchpad.net/ubuntu/+source/busybox/1:1.38.0-3ubuntu5`）获取。
- **initramfs 文件系统工具与运行库**：均为官方未修改的 Ubuntu 26.04（`resolute`）ARM64 软件包产物：
  - `e2fsprogs` **`1.47.2-3ubuntu4`**（`e2fsck`、`resize2fs`、`libext2fs.so.2`、`libe2p.so.2`、`libcom_err.so.2` — `GPL-2.0` / `LGPL-2.0` / `MIT`；`apt-get source e2fsprogs`）
  - `glibc` **`2.43-2ubuntu2.8`**（`libc.so.6`、`ld-linux-aarch64.so.1` — `LGPL-2.1-or-later`；`apt-get source glibc`）
  - `util-linux` **`2.41.3-3ubuntu2.4`**（`libblkid.so.1`、`libuuid.so.1` — `LGPL-2.1-or-later` / `BSD-3-Clause`；`apt-get source util-linux`）
- **AudioReach 音频拓扑（`BSD-3-Clause`）**：由上游 Linaro `audioreach-topology` 合入 [patches/userspace/0004-audioreach-y700-displayport-audio-topology.patch](patches/userspace/0004-audioreach-y700-displayport-audio-topology.patch) 编译。

### 2.2 自定义 PIE 重编译版 `dolphin-emu`（`GPL-2.0-or-later`）

- **精确上游与源码版本**：未修改任何 C/C++ 源码，直接基于 Ubuntu 26.04（`resolute`）官方源码包 `dolphin-emu` **`2512+dfsg-3`**（上游 Dolphin `2512`，Git 提交 `2614969fa80dfeb87d2a4ad3bdaa703237127074`，`https://github.com/dolphin-emu/dolphin`；Ubuntu 源码包经 `apt-get source dolphin-emu` 或 `https://launchpad.net/ubuntu/+source/dolphin-emu/2512+dfsg-3` 获取）。
- **构建参数变更**：仅修改 `debian/rules` 中一行加固选项以开启 ARM64 PIE（产出 `BIND_NOW` + `PIE` 可执行文件），在 Ubuntu 26.04 ARM64（`GCC 15.2.0`）下构建：
  ```bash
  apt-get source dolphin-emu
  cd dolphin-emu-2512+dfsg
  sed -i 's/hardening=+all,-pie/hardening=+all/' debian/rules
  DEB_BUILD_OPTIONS="nocheck parallel=6" dpkg-buildpackage -b -uc -us
  ```

### 2.3 `/opt/wine-wow64` — Kron4ek Wine WoW64（`LGPL-2.1-or-later`）

- **精确分发版本**：未修改的上游 **Kron4ek Wine-Builds `11.23`**（`wine-11.23-amd64-wow64.tar.xz`），发布页：`https://github.com/Kron4ek/Wine-Builds/releases/tag/11.23`。
- **对应源码与构建仓库**：上游 Wine `11.23`（`https://gitlab.winehq.org/wine/wine/-/tags/wine-11.23` / `https://dl.winehq.org/wine/source/11.x/wine-11.23.tar.xz`）及 Kron4ek 公开构建脚本与补丁仓库（`https://github.com/Kron4ek/Wine-Builds`）。

### 2.4 其他用户态开源组件

- 经过补丁修改的用户态组件（`PipeWire`、`iio-sensor-proxy` `3.9`、Linaro `audioreach-topology`、`libcamera` `0.7.0`、`qcom-va-driver`、`MangoHud` `v0.8.4`、`tb322fc-hall-lid`）均与 [patches/userspace/](patches/userspace/) 内补丁一一对应。
- 未修改的 ARM64 `librnnoise_ladspa.so` 编译自上游 `werman/noise-suppression-for-voice`（`GPL-3.0-only`，`https://github.com/werman/noise-suppression-for-voice`）。
- 其余未修改的 Ubuntu 26.04（`resolute`）ARM64 官方 APT 软件包，对应源码均由 Ubuntu 官方 `deb-src` 源（`ports.ubuntu.com` / `launchpad.net/ubuntu`）提供。

## 3. 厂商闭源硬件固件与单机校准数据

本仓库**仅提供开源内核/用户态源码、补丁、配置、脚本与技术文档**。高通、联想、Cirrus Logic、Novatek 等厂商的闭源硬件固件（Wi-Fi、蓝牙、ADSP/CDSP/SLPI、GPU ZAP/SQE/GMU、VPU20、触控固件）以及每台平板独有的 `persist` 扬声器出厂校准数据，**均不随本仓库分发**。安装时请从自己合法拥有的平板分区本地提取，路径对照见 [docs/MANUAL-INSTALL.zh-CN.md](docs/MANUAL-INSTALL.zh-CN.md)。

## 4. 本仓库之外的桌面层与无附加限制声明

官网演示里的图形控制中心、后台守护进程、多系统启动器和刷机工具由我单独维护，不在本仓库中发布，也不适用本仓库的许可证；它们的使用条件以各自发布页或随附说明为准。

本仓库之外的任何软件、服务或条款，**均不影响、不限制、也不改变**用户依据 `GPL-2.0`、`GPL-3.0`、`LGPL-2.1`、`BSD` 或 `MIT` 等开源许可证对本仓库及第 2 节所列全部开源组件享有的完整使用、修改与再分发权利。

## 5. 声明

这是个人维护的技术移植项目，与联想、高通等厂商无任何官方关联。各商标归其相应权利人所有。本仓库软件按“现状（AS IS）”提供，不附带任何担保。
