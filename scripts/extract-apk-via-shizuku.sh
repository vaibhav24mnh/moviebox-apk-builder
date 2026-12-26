#!/usr/bin/env bash
#
# extract-apk-via-shizuku.sh
#
# Pull an installed APK (e.g. MovieBox) from an Android device using Shizuku
# to gain the permissions needed to read protected app directories, then
# copy it out via `adb pull` / `adb exec-out`.
#
# Prerequisites on the Android device:
#   - Shizuku app installed and started (adb or wireless pairing)
#   - Developer options + USB debugging (or wireless debugging) enabled
#
# Prerequisites on this machine:
#   - adb in PATH (platform-tools)
#   - Device authorized and reachable: `adb devices`
#
set -euo pipefail

APK_PACKAGE="${1:-}"   # e.g. com.moviebox.app  (or whatever the real package id is)
OUT_DIR="${2:-.}"
DEST_NAME="${3:-moviebox.apk}"

usage() {
  cat <<EOF
Usage: $0 <package-id> [output-dir] [dest-apk-name]

Example:
  $0 com.moviebox.app ./build moviebox.apk

Env overrides:
  SHIZUKU_PACKAGE  package name of Shizuku (default: moe.shizuku.privileged.api)
EOF
  exit 1
}

if [[ -z "$APK_PACKAGE" ]]; then
  echo "error: package id required" >&2
  usage
fi

mkdir -p "$OUT_DIR"

SHIZUKU_PKG="${SHIZUKU_PACKAGE:-moe.shizuku.privileged.api}"

echo "==> Checking device connection..."
if ! adb get-state >/dev/null 2>&1; then
  echo "error: no adb device reachable. Is Shizuku started and USB/wireless debugging on?" >&2
  exit 1
fi

echo "==> Confirming Shizuku is running..."
if ! adb shell pm dump "$SHIZUKU_PKG" >/dev/null 2>&1; then
  echo "error: Shizuku package '$SHIZUKU_PKG' not found on device." >&2
  exit 1
fi

echo "==> Resolving install path for $APK_PACKAGE..."
APK_PATH=$(adb shell pm path "$APK_PACKAGE" 2>/dev/null | tr -d '\r' | sed -n 's/^package://p')

if [[ -z "$APK_PATH" ]]; then
  echo "error: could not find package '$APK_PACKAGE' on device." >&2
  echo "    Tip: list packages with: adb shell pm list packages | grep -i movie" >&2
  exit 1
fi

echo "    APK path on device: $APK_PATH"

# Shizuku gives us a privileged shell so we can chmod/cp readable APKs out of
# app-private directories before pulling them.
echo "==> Making APK readable via Shizuku privileged shell..."
adb shell sh -c "
  appops set $APK_PACKAGE android:read_external_storage allow 2>/dev/null || true
  chmod 644 $APK_PATH 2>/dev/null || true
  cp $APK_PATH /sdcard/Download/moviebox-extracted.apk 2>/dev/null || true
" 2>/dev/null || true

echo "==> Pulling APK to $OUT_DIR/$DEST_NAME..."
if adb pull "$APK_PATH" "$OUT_DIR/$DEST_NAME" 2>/dev/null; then
  :
elif adb pull "/sdcard/Download/moviebox-extracted.apk" "$OUT_DIR/$DEST_NAME" 2>/dev/null; then
  :
else
  echo "error: failed to pull APK. Try copying manually:" >&2
  echo "    adb pull $APK_PATH $OUT_DIR/$DEST_NAME" >&2
  exit 1
fi

echo ""
echo "==> Done. APK saved to: $OUT_DIR/$DEST_NAME"
ls -lh "$OUT_DIR/$DEST_NAME"
