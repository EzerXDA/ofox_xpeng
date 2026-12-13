#!/usr/bin/env bash
# Stage xpeng service, module and firmware files before ramdisk packaging.
# Supports both Linux 6.6 and Linux 5.4 (selected via $1 or XPENG_KERNEL).
set -euo pipefail

KVER="${XPENG_KERNEL:-6.6}"
if [[ "${1:-}" == "5.4" || "${1:-}" == "6.6" ]]; then
  KVER="$1"
  shift
fi

ROOT=""
if [[ -n "${1:-}" && -d "${1}" ]]; then
  ROOT="$1"
elif [[ -n "${TARGET_RECOVERY_ROOT_OUT:-}" && -d "${TARGET_RECOVERY_ROOT_OUT}" ]]; then
  ROOT="${TARGET_RECOVERY_ROOT_OUT}"
elif [[ -n "${OUT:-}" && -d "${OUT}/recovery/root" ]]; then
  ROOT="${OUT}/recovery/root"
elif [[ -n "${OUT_DIR:-}" && -d "${OUT_DIR}/target/product/xpeng/recovery/root" ]]; then
  ROOT="${OUT_DIR}/target/product/xpeng/recovery/root"
elif [[ -d "out-ofox-${KVER}/target/product/xpeng/recovery/root" ]]; then
  ROOT="out-ofox-${KVER}/target/product/xpeng/recovery/root"
elif [[ -d out-ofox/target/product/xpeng/recovery/root ]]; then
  ROOT="out-ofox/target/product/xpeng/recovery/root"
elif [[ -d out/target/product/xpeng/recovery/root ]]; then
  ROOT="out/target/product/xpeng/recovery/root"
else
  echo "prepare-ramdisk: recovery root not found (arg='${1:-}' OUT='${OUT:-}' cwd=$PWD)" >&2
  exit 1
fi

DT_DIR="$(cd "$(dirname "$0")" && pwd)"
DT_ROOT="$DT_DIR/root"
MOD_SRC="$DT_DIR/modules/$KVER"

echo "xpeng prepare-ramdisk: kernel=$KVER root=$ROOT"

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
# TWRP/OrangeFox may still copy HIDL boot-hal-1-2; drop it so nothing mmaps vendor HALs.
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
if [[ -x "$ROOT/system/bin/hw/android.hardware.boot-service.qti.recovery" ]]; then
  echo "xpeng prepare-ramdisk: AIDL boot-service.qti.recovery present"
else
  echo "xpeng prepare-ramdisk: WARNING missing android.hardware.boot-service.qti.recovery" >&2
fi

# Kernel-specific module staging:
# - 6.6: vendor_dlkm supplements in /lib/modules
# - 5.4: self-contained Motokernel recovery modules in /vendor/lib/modules
#   (including msm_drm.ko so display works on ANY 5.4 ROM regardless of
#   vendor_boot vermagic, e.g. RisingOS/Lineage/Stock 5.4).
rm -rf "$ROOT/lib/modules" "$ROOT/vendor/lib/modules"
if [[ "$KVER" == "5.4" ]]; then
  mkdir -p "$ROOT/vendor/lib/modules"
  if [[ -d "$MOD_SRC" ]]; then
    cp -a "$MOD_SRC/." "$ROOT/vendor/lib/modules/"
  fi
else
  mkdir -p "$ROOT/lib/modules"
  if [[ -d "$MOD_SRC" ]]; then
    install -m 0644 "$MOD_SRC/"*.ko \
      "$MOD_SRC/"modules.{dep,softdep,load.recovery} "$ROOT/lib/modules/"
  fi
fi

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

# Motokernel 5.4 initramfs size budget: trim terminfo (12MB), extra languages,
# nano/network bins, unused AOSP recovery PNGs, and strip ELFs.
if [[ "$KVER" == "5.4" ]]; then
  if [[ -d "$ROOT/system/etc/terminfo" ]]; then
    find "$ROOT/system/etc/terminfo" -type f \
      ! -name 'linux' ! -name 'xterm' ! -name 'xterm-256color' ! -name 'dumb' ! -name 'vt100' \
      -delete 2>/dev/null || true
    find "$ROOT/system/etc/terminfo" -type d -empty -delete 2>/dev/null || true
  fi
  if [[ -d "$ROOT/twres/languages" ]]; then
    find "$ROOT/twres/languages" -type f -name '*.xml' \
      ! -name 'en.xml' ! -name 'pt_BR.xml' ! -name 'pt_PT.xml' ! -name 'es.xml' ! -name 'zh_CN.xml' \
      -delete 2>/dev/null || true
  fi
  rm -rf \
    "$ROOT"/ramdisk-files.txt \
    "$ROOT"/ramdisk-files.sha256sum \
    "$ROOT"/system/etc/nano \
    "$ROOT"/system/etc/microhttpd_webui \
    "$ROOT"/system/etc/init/ttyd.rc \
    "$ROOT"/system/etc/init/microhttpd.rc \
    "$ROOT"/res/images/*_text.png \
    "$ROOT"/res/images/loop*.png \
    "$ROOT"/system/bin/nano \
    "$ROOT"/system/bin/ttyd \
    "$ROOT"/system/bin/microhttpd \
    "$ROOT"/system/bin/exfat-fuse \
    "$ROOT"/system/bin/mkexfatfs \
    "$ROOT"/system/bin/fsckexfat \
    "$ROOT"/system/bin/logd \
    "$ROOT"/system/bin/logcat \
    "$ROOT"/system/bin/update_verifier \
    "$ROOT"/system/bin/fastbootd \
    "$ROOT"/system/lib64/libclang_rt.ubsan_standalone-aarch64-android.so

  STRIP_BIN=""
  for c in \
    "${ANDROID_HOST_OUT:-}/bin/llvm-strip" \
    "${ANDROID_BUILD_TOP:-}/out/host/linux-x86/bin/llvm-strip" \
    "${OUT_DIR:-out}/host/linux-x86/bin/llvm-strip" \
    prebuilts/clang/host/linux-x86/clang-*/bin/llvm-strip \
    llvm-strip
  do
    if [[ -x "$c" ]]; then
      STRIP_BIN="$c"
      break
    fi
  done
  if [[ -n "$STRIP_BIN" && -x "$STRIP_BIN" ]]; then
    echo "xpeng prepare-ramdisk: stripping ELFs for 5.4 ramdisk budget ($STRIP_BIN)"
    while IFS= read -r -d '' f; do
      [[ "$(file -b "$f" 2>/dev/null || true)" == *ELF* ]] || continue
      "$STRIP_BIN" --strip-unneeded "$f" 2>/dev/null || true
    done < <(find "$ROOT" \( -type f -name '*.so' -o -type f -path '*/bin/*' -o -type f -path '*/sbin/*' \) -print0 2>/dev/null)
  fi
fi

echo "xpeng prepare-ramdisk ($KVER): $(du -sh "$ROOT" | awk '{print $1}')"
