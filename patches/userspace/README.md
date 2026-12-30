# Companion Open-Source Userspace Patches

These patches target upstream open-source userspace components that pair with the kernel patches in `patches/kernel/` to achieve full hardware parity on Lenovo Legion Y700 (2023 / `TB320FC`). Each patch follows its upstream project's license.

| Patch | Target Project | Upstream License | Purpose |
|---|---|---|---|
| `0001-pipewire-libspa-libcamera-dynamic-display-orientation.patch` | PipeWire (`spa/plugins/libcamera`) | MIT | Tracks live 4-way display rotation so camera preview stays upright in portrait and landscape |
| `0002-iio-sensor-proxy-ssc-init-before-dbus-name.patch` | `iio-sensor-proxy` `3.9` (SSC backend) | GPL-3.0 | Fixes startup race where D-Bus name was claimed before SLPI sensor probing finished (superseded by cumulative `0009`) |
| `0003-iio-sensor-proxy-android-rotation-debounce.patch` | `iio-sensor-proxy` `3.9` (SSC backend) | GPL-3.0 | Adds 500 ms orientation debounce for smooth tablet auto-rotation (includes `0002`; superseded by cumulative `0009`) |
| `0004-audioreach-y700-displayport-audio-topology.patch` | Linaro `audioreach-topology` | BSD-3-Clause | Adds `MultiMedia5 -> DISPLAY_PORT_RX_0` topology for USB-C DisplayPort hardware audio |
| `0005-libcamera-softisp-awb-ccm-agc-and-y700-sensors.patch` | `libcamera` 0.7.0 (`Simple` / GPU `DebayerEGL`) | LGPL-2.1 | Fixes black-level normalization, AWB/CCM highlight clipping, AGC metering, and adds `hi1339`/`s5k4h7`/`sc202cs` sensor helpers |
| `0006-libva-v4l2-coherent-bigcore-copy-and-hevc-fastpath.patch` | `qcom-va-driver` (`libva-v4l2`) | MIT | Auto-selects big-core-pinned work-stealing coherent CPU copy on `MsmCoherent` surfaces, adds async `glFlush` GPU copy, and fast-paths HEVC/H.264 slice header rewriting for zero-drop 4K60 & 8K30 browser playback |
| `0007-mangohud-sm8475-adreno-battery-hwmon.patch` | MangoHud `v0.8.4` | MIT | Adds Qualcomm Adreno (`msm_dpu`) fdinfo load/VRAM and devfreq GPU clock, `gpu_top_thermal` / `cpu7_top_thermal` hwmon fallback, non-`BAT*` `power_supply` (`qcom-battmgr-bat`) battery telemetry, and 10 Hz `mangoapp` redraw throttling |
| `0008-tb322fc-hall-lid-tablet-mode-and-debounce.patch` | [`tb322fc-archlinux`](https://github.com/Alchemist-Aloha/tb322fc-archlinux) (`tb322fc-hall-lid`) | GPL-3.0-or-later | Asserts `SW_TABLET_MODE=1` on startup so GNOME keeps auto-rotation active with mice/keyboards attached, and adds 250 ms Hall debounce across `s2idle` resume |
| `0009-iio-sensor-proxy-fix-empty-compass-spam-and-als-deadband.patch` | `iio-sensor-proxy` `3.9` (`0085ddf`) | GPL-3.0 | Cumulative patch against vanilla `3.9` (includes `0002` + `0003`): skips empty per-client `PropertiesChanged` compass/sensor broadcasts, fixes `GList` leak in `send_dbus_event()`, and adds a `MAX(1.0 lux, 2.5%)` ALS deadband to suppress 9 Hz D-Bus wakeups |
