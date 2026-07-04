#!/usr/bin/env bash
# Install KeyFlip to /Applications for a stable path (macOS ties Accessibility to the app file).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/build/KeyFlip.app"
DEST="/Applications/KeyFlip.app"

if [[ ! -d "$SRC" ]]; then
  echo "Сначала соберите приложение: ./build_app.sh"
  exit 1
fi

killall KeyFlip 2>/dev/null || true
sleep 0.3

if [[ -d "$DEST" ]]; then
  rm -rf "$DEST"
fi

cp -R "$SRC" "$DEST"
xattr -cr "$DEST" 2>/dev/null || true

echo "Установлено: $DEST"
echo ""
echo "Если KeyFlip ещё не в Универсальном доступе:"
echo "  Системные настройки → Конфиденциальность → Универсальный доступ"
echo "  Перетащите /Applications/KeyFlip.app в список"
echo ""
echo "Запуск: open -a KeyFlip"
