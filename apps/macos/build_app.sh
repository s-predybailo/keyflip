#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
MACOS_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT="$ROOT/apps/macos/KeyFlip.xcodeproj"
SCHEME="KeyFlip"
BUILD_DIR="$ROOT/apps/macos/build"
LOG="$BUILD_DIR/build.log"
APP="$BUILD_DIR/KeyFlip.app"

mkdir -p "$BUILD_DIR"

if [[ -x "$MACOS_DIR/render_icons.sh" && -f "$MACOS_DIR/KeyFlip/Assets.xcassets/AppIcon.appiconset/AppIcon.svg" ]]; then
  "$MACOS_DIR/render_icons.sh" || true
fi

echo "Сборка KeyFlip..."
if ! xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  build 2>&1 | tee "$LOG"; then
  echo ""
  echo "=== ОШИБКА СБОРКИ ==="
  grep -E "error:" "$LOG" || true
  exit 1
fi

if [[ -d "$APP" ]]; then
  echo ""
  echo "Собрано: $APP"
  echo ""
  echo "Чтобы разрешения не сбрасывались при обновлениях:"
  echo "  ./install_app.sh   — установить в /Applications/KeyFlip.app"
  echo ""
  echo "Или укажите DEVELOPMENT_TEAM в Config/KeyFlip.xcconfig (подпись Apple Development)."
else
  echo "Ожидался файл: $APP"
  exit 1
fi
