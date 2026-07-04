#!/usr/bin/env bash
# Render vector AppIcon.svg into all macOS icon sizes (pixel-perfect, full bleed).
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SVG="$DIR/KeyFlip/Assets.xcassets/AppIcon.appiconset/AppIcon.svg"
ICONSET="$DIR/KeyFlip/Assets.xcassets/AppIcon.appiconset"

if [[ ! -f "$SVG" ]]; then
  echo "SVG not found: $SVG"
  exit 1
fi

if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "rsvg-convert not found — using committed PNG icons (brew install librsvg to regenerate)"
  exit 0
fi

render() {
  local size="$1"
  local out="$2"
  rsvg-convert -w "$size" -h "$size" "$SVG" -o "$out"
}

for size in 16 32 128 256 512; do
  render "$size" "$ICONSET/icon_${size}x${size}.png"
  render $((size * 2)) "$ICONSET/icon_${size}x${size}@2x.png"
done

echo "Icons rendered to $ICONSET"
for f in "$ICONSET"/icon_*.png; do
  sips -g pixelWidth -g pixelHeight "$f" 2>/dev/null | paste - - | awk -v n=$(basename "$f") '{printf "%s: %s x %s\n", n, $2, $4}'
done
