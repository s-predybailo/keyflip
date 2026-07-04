#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PROJECT="$ROOT/apps/macos/KeyFlip.xcodeproj"
SCHEME="KeyFlip"
BUILD_DIR="$ROOT/apps/macos/build"
LOG="$BUILD_DIR/build.log"

mkdir -p "$BUILD_DIR"

echo "Building KeyFlip..."
if ! xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  build 2>&1 | tee "$LOG"; then
  echo ""
  echo "=== BUILD FAILED — errors: ==="
  grep -E "error:" "$LOG" || true
  exit 1
fi

APP="$BUILD_DIR/DerivedData/Build/Products/Release/KeyFlip.app"
if [[ -d "$APP" ]]; then
  rm -rf "$BUILD_DIR/KeyFlip.app"
  cp -R "$APP" "$BUILD_DIR/KeyFlip.app"
  echo "Built: $BUILD_DIR/KeyFlip.app"
else
  echo "Build finished — locate KeyFlip.app under $BUILD_DIR/DerivedData"
fi
