# OrangeFox Recovery — Motorola Moto G200 5G / Edge S30

Unofficial OrangeFox Recovery port for XPENG, running on Linux kernel 6.6.

## Device Information

| Component | Details |
|---|---|
| Device | Motorola Moto G200 5G / Edge S30 |
| Codename | xpeng |
| SoC | Qualcomm Snapdragon 888+ |
| Architecture | ARM64 |
| Kernel | 6.6.144 |
| Recovery | OrangeFox R12.0_1 |
| Source Branch | fox_16.0 |
| Target ROM | Android 17 |
| Display | 1080 x 2460 |
| Maintainer | EzerMod |
| Status | Stable Release Candidate |

## Working Features

- [x] Recovery boot with Linux kernel 6.6
- [x] Touchscreen
- [x] Graphical interface
- [x] FBE decryption
- [x] Internal storage access
- [x] ADB
- [x] Battery percentage
- [x] Charging indicator
- [x] Vibration and haptic feedback
- [x] ADSP initialization
- [x] PMIC GLINK initialization
- [x] Format Data
- [x] Dynamic partition handling during Format Data
- [x] ADB Sideload
- [x] Sideload completion without infinite loading
- [x] Functional A/B slot switching

## Latest Changes

### Kernel and Hardware

- Adapted the recovery device tree for kernel 6.6.144.
- Integrated XPENG-specific kernel modules.
- Fixed SMP2P and QRTR initialization.
- Fixed ADSP and PMIC GLINK initialization.
- Fixed battery reporting and charging detection.
- Enabled Qualcomm HV haptics.
- Integrated QPNP PBS and haptics kernel modules.

### Recovery

- Confirmed FBE decryption.
- Confirmed Format Data functionality.
- Improved dynamic partition handling.
- Confirmed successful ADB Sideload completion.
- Resolved infinite loading after sideload.
- Preserved native Motorola dual-LUN boot control.
- Corrected A/B slot counting in the Boot Control HAL.

### User Interface

- Increased status bar height from 72 to 120.
- Adjusted left and right status bar margins.
- Updated clock positioning.
- Configured maximum brightness to 2047.

The latest UI and slot-count changes require validation
in a new recovery build.

## Known Issues

- Slot switching changes the selected boot slot correctly,
  but the Boot Control HAL may return an operation failure.
- Latest status bar adjustments require visual verification.
- Extended stability testing is recommended.

## Build Instructions

Initialize the OrangeFox source workspace:

```bash
mkdir -p ~/ofox
cd ~/ofox

repo init --depth=1 \
    -u https://gitlab.com/OrangeFox/Manifest.git \
    -b fox_16.0

repo sync -c -j$(nproc)
```

Clone the device tree and required Qualcomm common tree:

```bash
git clone -b android-16.0-6.6 \
    https://github.com/EzerXDA/ofox_xpeng.git \
    device/motorola/xpeng

git clone -b android-12.1 \
    https://github.com/TeamWin/android_device_qcom_common.git \
    device/qcom/common
```

Apply the required patches:

```bash
patch -d device/qcom/common -p1 \
    < device/motorola/xpeng/patches/gpt-utils/0007-commit-backup-gpt.patch

patch -d hardware/interfaces/boot -p1 \
    < device/motorola/xpeng/patches/hardware/0006-bootcontrol-tryGetService.patch

find device/motorola/xpeng -type f -name "*.sh" \
    -exec chmod +x {} \;
```

Configure the build environment:

```bash
unset OUT_DIR OUT_DIR_COMMON_BASE ANDROID_PRODUCT_OUT OUT

export OUT_DIR="$PWD/out-ofox"
export FOX_BUILD_DEVICE=xpeng
export ALLOW_MISSING_DEPENDENCIES=true
export LC_ALL=C

source build/envsetup.sh
lunch twrp_xpeng-bp2a-eng

mka bootimage -j$(nproc)
```

### Build Notes

Depending on the OrangeFox source revision and build host,
additional local workarounds may be required:

- OpenAES dependency handling when encrypted backups are excluded.
- Private temporary directories on shared build servers.
- Custom OUT_DIR support in recovery/prepare-ramdisk.sh.

These local workarounds are not guaranteed to be included
in this device tree.

### Output

```text
out-ofox/target/product/xpeng/
```

Expected OrangeFox artifacts:

```text
OrangeFox-R12.0_1-Unofficial-xpeng.img
OrangeFox-R12.0_1-Unofficial-xpeng.zip
```

## Installation and Testing

Temporary boot is recommended:

```bash
fastboot boot OrangeFox-R12.0_1-Unofficial-xpeng.img
```

A compatible kernel 6.6 ROM, vendor_boot and DTBO
are required.

Do not permanently flash the recovery image to the boot
partition unless the installation method has been verified.

Always back up important data before testing recovery builds.

## Project Goals

- Provide a reliable custom recovery for XPENG.
- Maintain compatibility with kernel 6.6.
- Preserve encryption and dynamic partition support.
- Improve recovery usability and stability.
- Provide a reusable hardware foundation for future
  TWRP and PitchBlack Recovery ports.

## Credits

- EzerMod — XPENG adaptation, debugging and maintenance.
- OrangeFox Recovery Team.
- TeamWin Recovery Project.
- LineageOS Team.
- Motorola Mobility.
- Qualcomm.
- All XPENG kernel and device tree contributors.
- Everyone who helped test this recovery.

## Disclaimer

This is an unofficial community project.

You are responsible for modifications made to your device.
Always keep backups and compatible stock firmware available.

---

Made for XPENG. Built with passion.