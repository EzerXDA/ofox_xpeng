#!/system/bin/sh
#
# Load display & core stack as early as possible (before recovery GUI).
#
# Case 1 (Reflashed into a ROM's boot.img):
#   first-stage init already loaded matching modules from the ROM's vendor_boot
#   (/lib/modules), so /dev/dri/card0 is already up. We only run a lightweight
#   fallback on /lib/modules.
# Case 2 (fastboot boot OrangeFox.img over a ROM with a different 6.6 kernel):
#   first-stage init skipped mismatched vendor_boot modules. If uname -r matches
#   our bundled 6.6.144-moto-gac3b307b8bb6 kernel and /dev/dri/card0 is missing,
#   load the full self-contained set from /system/lib/modules_ofox.
#

OFOX_MODS=/system/lib/modules_ofox

if [ ! -e /dev/dri/card0 ] && [ -f "$OFOX_MODS/modules.load.recovery" ]; then
	case "$(uname -r 2>/dev/null)" in
		*gac3b307b8bb6*)
			while IFS= read -r _mod; do
				[ -n "$_mod" ] || continue
				[ -f "$OFOX_MODS/$_mod" ] || continue
				insmod "$OFOX_MODS/$_mod" 2>/dev/null || true
			done < "$OFOX_MODS/modules.load.recovery"
			;;
	esac
fi

load() {
	[ -f "/lib/modules/$1" ] || return 0
	insmod "/lib/modules/$1" 2>/dev/null || true
	return 0
}

if [ ! -e /dev/dri/card0 ]; then
	load mmi_annotate.ko
	load mmi_info.ko
	load mmi_relay.ko
	load sensors_class.ko
	load msm_drm.ko
	load touchscreen_mmi.ko
	load nova_0flash_mmi.ko
fi

exit 0
