#!/usr/bin/env bash
#
# extract-moviebox-apk.sh
#
# Pulls the MovieBox APK from shared storage on the Android device via adb.
# /storage/emulated/0/ is public storage, so Shizuku/root is NOT required.
#
# Prerequisites:
#   - adb in PATH (platform-tools)
#   - Device reachable: `adb devices`
#
set -euo pipefail

SRC="${1:-/storage/emulated/0/MT2/apks/MovieBox_4.0.05.1217.03.apk}"
OUT_DIR="${2:-.}"
DEST_NAME="${3:-MovieBox_4.0.05.1217.03.apk}"

usage() {
  cat <<EOF
Usage: $0 [source-apk-on-device] [output-dir] [dest-name]

Default source: $SRC

Example:
  $0 /storage/emulated/0/MT2/apks/MovieBox_4.0.05.1217.03.apk ./build MovieBox.apk
EOF
  exit 1
}

mkdir -p "$OUT_DIR"

echo "==> Checking adb device..."
if ! adb get-state >/dev/null 2>&1; then
  echo "error: no adb device reachable. Enable USB debugging and authorize this computer." >&2
  exit 1
fi

echo "==> Verifying APK exists on device..."
if ! adb shell test -f "$SRC" 2>/dev/null; then
  echo "error: APK not found at $SRC on device." >&2
  echo "    Check the path with: adb shell ls -l $(dirname "$SRC")" >&2
  exit 1
fi

echo "    Found: $SRC"

echo "==> Pulling APK to $OUT_DIR/$DEST_NAME..."
adb pull "$SRC" "$OUT_DIR/$DEST_NAME"

echo ""
echo "==> Done. APK saved to: $OUT_DIR/$DEST_NAME"
ls -lh "$OUT_DIR/$DEST_NAME"
echo ""
echo "Next: push this APK to your GitHub repo so the Action can recompile it."
