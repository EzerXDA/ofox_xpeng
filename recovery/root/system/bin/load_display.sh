#!/system/bin/sh
#
# Display & touch fallback loader (first-stage init already loads either the
# ROM's vendor_boot /lib/modules/*.ko or the bundled /lib/modules/ofox/*.ko).
#

load() {
	for _dir in /lib/modules /lib/modules/ofox; do
		[ -f "$_dir/$1" ] || continue
		insmod "$_dir/$1" 2>/dev/null && return 0
	done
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
