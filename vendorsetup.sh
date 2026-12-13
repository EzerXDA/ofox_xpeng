#
# Copyright (C) 2026 The Android Open Source Project
# Copyright (C) 2026 SebaUbuntu's TWRP device tree generator
#
# SPDX-License-Identifier: Apache-2.0
#
# OrangeFox (fox_16.0) build vars for xpeng on the 6.6 kernel port.
# Lunch: twrp_xpeng-eng
#
# FOX_* vars must be exported here or on the command line (not in .mk files).
# They are only set when FOX_BUILD_DEVICE=xpeng, so sourcing envsetup.sh for
# another device is not affected.
#

FDEVICE="xpeng"

if [ "$FOX_BUILD_DEVICE" = "$FDEVICE" ]; then
	export LC_ALL="C"
	export ALLOW_MISSING_DEPENDENCIES=true

	# Virtual A/B, recovery-as-boot, no MIUI
	export FOX_AB_DEVICE=1
	export FOX_VIRTUAL_AB_DEVICE=1
	export OF_NO_REFLASH_CURRENT_ORANGEFOX=0
	export FOX_VANILLA_BUILD=1
	export OF_DISABLE_MIUI_SPECIFIC_FEATURES=1
	export OF_NO_TREBLE_COMPATIBILITY_CHECK=1
	export FOX_TARGET_DEVICES="xpeng"
	export FOX_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
	export FOX_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"

	# Prebuilt kernel (5.4 or 6.6, selected via XPENG_KERNEL)
	export XPENG_KERNEL="${XPENG_KERNEL:-6.6}"
	export OF_FORCE_PREBUILT_KERNEL=1

	# Decryption: QTI Keymaster 4.1 (qseecomd + keymaster@4.1-service-qti)
	export OF_DEFAULT_KEYMASTER_VERSION=4.1

	# Battery: legacy sysfs path published by init_thermal.sh
	# (TW_CUSTOM_BATTERY_PATH=/tmp/twrp_battery in BoardConfig.mk)
	export OF_USE_LEGACY_BATTERY_SERVICES=1

	# Screen 1080x2460 with a centred punch-hole camera, no hardware keys
	export OF_SCREEN_H=2460
	export OF_STATUS_H=100
	export OF_STATUS_INDENT_LEFT=48
	export OF_STATUS_INDENT_RIGHT=48
	export OF_HIDE_NOTCH=1
	export OF_ALLOW_DISABLE_NAVBAR=0
	export OF_FLASHLIGHT_ENABLE=0
	export OF_USE_GREEN_LED=0

	export OF_QUICK_BACKUP_LIST="/boot;/data;"

	# Format Data on FBE + metadata encryption (as the official garnet
	# fox_12.1/fox_16.0 trees): unbind /sdcard before mkfs, drop the userdata dm device
	# with dmctl and wipe /metadata afterwards. These replace the twrp-16.0
	# bootable/recovery patches 0005/0009/0010, which OrangeFox cannot use.
	export OF_UNBIND_SDCARD_F2FS=1
	export OF_USE_DMCTL=1
	export OF_WIPE_METADATA_AFTER_DATAFORMAT=1
	export OF_LOOP_DEVICE_ERRORS_TO_LOG=1

	# Ramdisk budget:
	# - 6.6 uses LZ4 (kernel has RD_LZ4 and no 32MB compressed cap).
	# - 5.4 uses gzip so ramdisk stays ~20-22MB (LZ4 hit 34MB > Motokernel 5.4 cap).
	# Do NOT use OF_USE_LZMA_COMPRESSION: neither kernel has RD_LZMA.
	if [ "$XPENG_KERNEL" = "5.4" ]; then
		unset OF_USE_LZ4_COMPRESSION
	else
		export OF_USE_LZ4_COMPRESSION=1
	fi
	export FOX_DELETE_AROMAFM=1
	export FOX_DELETE_MAGISK_ADDON=1

	export OF_MAINTAINER="${OF_MAINTAINER:-EzerMod (${XPENG_KERNEL})}"
	export FOX_MAINTAINER_PATCH_VERSION="${FOX_MAINTAINER_PATCH_VERSION:-1}"
fi
