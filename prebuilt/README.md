# Prebuilts for xpeng 6.6

The kernel is Linux 6.6.144-moto-g1fd7c567bfc1 from the supplied Evolution X
17.0 boot.img. The reference DTB and separate DTBO come from the matching
vendor_boot.img and dtbo.img. The G200 bootloader still reads the DTB from
vendor_boot and the overlays from the DTBO partition.

The recovery boot ramdisk supplements the installed vendor_boot with matching
vendor_dlkm modules for ADSP and charging. Its module dependency and load lists
are specific to this set of ROM images. Rebuild them and verify the module
versions together when updating the kernel.
