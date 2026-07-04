#!/usr/bin/env bash
# Create a distributable DMG for KeyFlip.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/build/KeyFlip.app"
VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist" 2>/dev/null || echo "0.1.0")}"
OUT_DIR="$DIR/build"
DMG_NAME="KeyFlip-${VERSION}.dmg"
DMG_PATH="$OUT_DIR/$DMG_NAME"
STAGING="$(mktemp -d)"

cleanup() { rm -rf "$STAGING"; }
trap cleanup EXIT

if [[ ! -d "$APP" ]]; then
  echo "Сначала соберите приложение: ./build_app.sh"
  exit 1
fi

echo "Создание DMG: $DMG_NAME"
rm -f "$DMG_PATH"

cp -R "$APP" "$STAGING/KeyFlip.app"
ln -s /Applications "$STAGING/Applications"

# UDZO = compressed read-only image
hdiutil create \
  -volname "KeyFlip" \
  -srcfolder "$STAGING" \
  -ov \
  -format UDZO \
  "$DMG_PATH" >/dev/null

echo "Готово: $DMG_PATH"
du -h "$DMG_PATH"
