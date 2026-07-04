#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PROJECT="$ROOT/apps/macos/KeyFlip.xcodeproj"
SCHEME="KeyFlip"
BUILD_DIR="$ROOT/apps/macos/build"

echo "Building KeyFlip..."
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  build

APP="$BUILD_DIR/DerivedData/Build/Products/Release/KeyFlip.app"
if [[ -d "$APP" ]]; then
  mkdir -p "$BUILD_DIR"
  rm -rf "$BUILD_DIR/KeyFlip.app"
  cp -R "$APP" "$BUILD_DIR/KeyFlip.app"
  echo "Built: $BUILD_DIR/KeyFlip.app"
else
  echo "Build finished — locate KeyFlip.app under $BUILD_DIR/DerivedData"
fi
