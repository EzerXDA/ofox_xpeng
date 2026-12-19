# Prebuilts for xpeng 6.6

The kernel is Linux 6.6.144-android15-0-moto-gdcc056659e5f from the updated
6.6 port boot.img (Vulkan 1.4 / fixed UFS kernel). The reference DTB and
separate DTBO come from the matching vendor_boot.img and dtbo.img. The G200
bootloader still reads the DTB from vendor_boot and the overlays from the
DTBO partition.

The recovery boot ramdisk supplements the installed vendor_boot with matching
vendor_dlkm modules for ADSP, charging, and haptics. Its module dependency
and load lists are specific to this set of ROM images. Rebuild them and verify
the module versions together when updating the kernel.
