#!/usr/bin/env bash
# Stage xpeng service, module and firmware files before ramdisk packaging.
set -euo pipefail
ROOT=""
if [[ -n "${1:-}" && -d "${1}" ]]; then
  ROOT="$1"
elif [[ -n "${TARGET_RECOVERY_ROOT_OUT:-}" && -d "${TARGET_RECOVERY_ROOT_OUT}" ]]; then
  ROOT="${TARGET_RECOVERY_ROOT_OUT}"
elif [[ -n "${OUT:-}" && -d "${OUT}/recovery/root" ]]; then
  ROOT="${OUT}/recovery/root"
elif [[ -n "${OUT_DIR:-}" && -d "${OUT_DIR}/target/product/xpeng/recovery/root" ]]; then
  ROOT="${OUT_DIR}/target/product/xpeng/recovery/root"
elif [[ -d out-ofox/target/product/xpeng/recovery/root ]]; then
  ROOT="out-ofox/target/product/xpeng/recovery/root"
elif [[ -d out/target/product/xpeng/recovery/root ]]; then
  ROOT="out/target/product/xpeng/recovery/root"
else
  echo "prepare-ramdisk: recovery root not found (arg='${1:-}' OUT='${OUT:-}' cwd=$PWD)" >&2
  exit 1
fi
DT_ROOT="$(cd "$(dirname "$0")/root" && pwd)"

# Wrap update_engine_sideload so forged 2099 SPL (Keymaster decrypt) does not
# look like an OTA security-patch downgrade → BCB --wipe_data / powerwash.
UE="$ROOT/system/bin/update_engine_sideload"
WRAP="$DT_ROOT/system/bin/update_engine_sideload.wrap"
if [[ -f "$UE" && -f "$WRAP" ]]; then
  if [[ ! -f "$ROOT/system/bin/update_engine_sideload.real" ]]; then
    mv "$UE" "$ROOT/system/bin/update_engine_sideload.real"
  else
    rm -f "$UE"
  fi
  cp -f "$WRAP" "$UE"
  chmod 0755 "$UE" "$ROOT/system/bin/update_engine_sideload.real"
  echo "xpeng prepare-ramdisk: installed update_engine_sideload SPL wrapper"
fi

# BootControl for update_engine: AIDL recovery HAL (no /vendor/lib64/hw overlay).
mkdir -p "$ROOT/system/etc/init" "$ROOT/system/etc/vintf/manifest" "$ROOT/system/bin/hw" "$ROOT/system/bin"
if [[ -f "$DT_ROOT/system/etc/recovery.fstab.default" ]]; then
  cp -f "$DT_ROOT/system/etc/recovery.fstab.default" "$ROOT/system/etc/recovery.fstab.default"
fi
if [[ -f "$DT_ROOT/system/etc/vintf/manifest/boot-service.qti.xml" ]]; then
  cp -f "$DT_ROOT/system/etc/vintf/manifest/boot-service.qti.xml" \
    "$ROOT/system/etc/vintf/manifest/boot-service.qti.xml"
fi
if [[ -f "$DT_ROOT/system/etc/init/android.hardware.boot-service.qti.recovery.rc" ]]; then
  cp -f "$DT_ROOT/system/etc/init/android.hardware.boot-service.qti.recovery.rc" \
    "$ROOT/system/etc/init/android.hardware.boot-service.qti.recovery.rc"
fi
# TWRP still copies HIDL boot-hal-1-2; drop it so nothing mmaps vendor HALs.
rm -f \
  "$ROOT"/system/etc/init/android.hardware.boot@1.0-service.rc \
  "$ROOT"/system/etc/init/android.hardware.boot@1.1-service.rc \
  "$ROOT"/system/etc/init/android.hardware.boot@1.2-service.rc \
  "$ROOT"/system/etc/vintf/manifest/android.hardware.boot@1.0.xml \
  "$ROOT"/system/etc/vintf/manifest/android.hardware.boot@1.1.xml \
  "$ROOT"/system/etc/vintf/manifest/android.hardware.boot@1.2.xml \
  "$ROOT"/system/bin/android.hardware.boot@1.0-service \
  "$ROOT"/system/bin/android.hardware.boot@1.1-service \
  "$ROOT"/system/bin/android.hardware.boot@1.2-service \
  "$ROOT"/vendor/bin/hw/android.hardware.boot@1.0-service \
  "$ROOT"/vendor/bin/hw/android.hardware.boot@1.1-service \
  "$ROOT"/vendor/bin/hw/android.hardware.boot@1.2-service
rm -f \
  "$ROOT"/vendor/lib64/hw/android.hardware.boot@1.0-impl-1.2.so \
  "$ROOT"/vendor/lib64/hw/android.hardware.boot@1.0-impl-1.2-qti.so \
  "$ROOT"/system/lib64/hw/android.hardware.boot@1.0-impl-1.2.so \
  "$ROOT"/system/lib64/hw/android.hardware.boot@1.0-impl-1.2-qti.so
if [[ -f "$DT_ROOT/system/bin/preformatdata.sh" ]]; then
  cp -f "$DT_ROOT/system/bin/preformatdata.sh" "$ROOT/system/bin/preformatdata.sh"
  chmod 0755 "$ROOT/system/bin/preformatdata.sh"
fi
# Ensure both system/lib64/libion.so and vendor/lib64/libion.so use the
# source-built dma-heap fallback (kernel 6.6 gdcc056659e5f drops /dev/ion).
PRODUCT_DIR="$(cd "$ROOT/../.." && pwd)"
if [[ -f "$PRODUCT_DIR/system/lib64/libion.so" ]]; then
  mkdir -p "$ROOT/system/lib64" "$ROOT/vendor/lib64"
  cp -f "$PRODUCT_DIR/system/lib64/libion.so" "$ROOT/system/lib64/libion.so"
  cp -f "$PRODUCT_DIR/system/lib64/libion.so" "$ROOT/vendor/lib64/libion.so"
  echo "xpeng prepare-ramdisk: staged source-built libion.so into system/lib64 and vendor/lib64"
elif [[ -f "$ROOT/system/lib64/libion.so" ]]; then
  mkdir -p "$ROOT/vendor/lib64"
  cp -f "$ROOT/system/lib64/libion.so" "$ROOT/vendor/lib64/libion.so"
fi
if [[ -x "$ROOT/system/bin/hw/android.hardware.boot-service.qti.recovery" ]]; then
  echo "xpeng prepare-ramdisk: AIDL boot-service.qti.recovery present"
else
  echo "xpeng prepare-ramdisk: WARNING missing android.hardware.boot-service.qti.recovery" >&2
fi

# Dual-kernel recovery modules layout:
# - NEVER place .ko files or modules.load in /lib/modules/ root so the ROM's
#   vendor_boot modules stay 100% untouched for normal Android boot after Reflash.
# - Place the bundled 6.6.144-moto-gac3b307b8bb6 set in /lib/modules/ofox/.
# - Generate a merged modules.dep (root entries + ofox/ entries) and a dual
#   modules.load.recovery (root vendor_boot modules first for Reflash, then
#   ofox/ modules for direct fastboot boot over any 6.6 ROM).
rm -rf "$ROOT/lib/modules" "$ROOT/system/lib/modules_ofox"
mkdir -p "$ROOT/lib/modules/ofox"
install -m 0644 "$DT_ROOT/lib/modules/"*.ko "$ROOT/lib/modules/ofox/"
install -m 0644 "$DT_ROOT/lib/modules/modules.alias" "$ROOT/lib/modules/modules.alias"
install -m 0644 "$DT_ROOT/lib/modules/modules.softdep" "$ROOT/lib/modules/modules.softdep"

# Merged modules.dep: keep root names (for ROM vendor_boot) + ofox/ prefixed names
{
  cat "$DT_ROOT/lib/modules/modules.dep"
  sed -E 's#(^|[[:space:]])([^[:space:]:]+\.ko)#\1ofox/\2#g' "$DT_ROOT/lib/modules/modules.dep"
} > "$ROOT/lib/modules/modules.dep"

# Dual modules.load.recovery: ROM vendor_boot modules first, then ofox/ fallback
{
  cat "$DT_ROOT/lib/modules/modules.load.recovery"
  sed -E 's#^([^[:space:]]+\.ko)$#ofox/\1#' "$DT_ROOT/lib/modules/modules.load.recovery"
} > "$ROOT/lib/modules/modules.load.recovery"
chmod 0644 "$ROOT/lib/modules/modules.dep" "$ROOT/lib/modules/modules.load.recovery"

if [[ -d "$DT_ROOT/vendor/firmware" ]]; then
  mkdir -p "$ROOT/vendor"
  cp -a "$DT_ROOT/vendor/firmware" "$ROOT/vendor/"
fi
# Kernel request_firmware searches /lib/firmware after firmware_class.path.
# Do NOT rely on ramdisk /vendor/firmware: mounting super vendor hides it, and
# sideload/format can leave that inode EUCLEAN ("Structure needs cleaning").
mkdir -p "$ROOT/lib/firmware" "$ROOT/system/etc/firmware"
if [[ -d "$DT_ROOT/vendor/firmware" ]]; then
  cp -f "$DT_ROOT/vendor/firmware/"*.bin "$ROOT/lib/firmware/" 2>/dev/null || true
  cp -f "$DT_ROOT/vendor/firmware/"*.bin "$ROOT/system/etc/firmware/" 2>/dev/null || true
  # DT boot/resume name is tm_novatek_ts_fw.bin (panel-supplier=tm). MMI doreflash
  # uses novatek_ts-NT36675-*-xpeng.bin. Same payload; both names must exist or
  # first unblank loads the DT name, fails, and IRQs stay at 0.
  for src in "$ROOT/lib/firmware/"novatek_ts-*.bin; do
    [[ -f "$src" ]] || continue
    cp -f "$src" "$ROOT/lib/firmware/tm_novatek_ts_fw.bin"
    cp -f "$src" "$ROOT/system/etc/firmware/tm_novatek_ts_fw.bin"
    break
  done
fi

# QTI vibrator chain. After Format Data, super /vendor is unmapped and only
# ramdisk /vendor remains. vibratorOL.impl dlopens libqtivibratoreffectoffload
# which is not produced by this tree — copy the DT prebuilts explicitly.
mkdir -p "$ROOT/vendor/lib64"
for lib in \
  libqtivibratoreffect.so \
  libqtivibratoreffectoffload.so \
  libexpat.so \
  vendor.qti.hardware.vibrator.impl.so \
  vendor.qti.hardware.vibratorOL.impl.so \
  vendor.qti.hardware.vibratorSel.impl.so
do
  if [[ -f "$DT_ROOT/vendor/lib64/$lib" ]]; then
    cp -f "$DT_ROOT/vendor/lib64/$lib" "$ROOT/vendor/lib64/"
    chmod 0644 "$ROOT/vendor/lib64/$lib"
  fi
done
if [[ -f "$DT_ROOT/system/lib64/libexpat.so" ]]; then
  mkdir -p "$ROOT/system/lib64"
  cp -f "$DT_ROOT/system/lib64/libexpat.so" "$ROOT/system/lib64/"
  chmod 0644 "$ROOT/system/lib64/libexpat.so"
fi

