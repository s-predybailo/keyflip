#!/usr/bin/env bash
# Sign KeyFlip.app for distribution.
# Without secrets: ad-hoc sign (users must allow in Gatekeeper on first launch).
# With APPLE_* secrets: Developer ID sign + notarization (smooth install).
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP="$DIR/build/KeyFlip.app"
ENTITLEMENTS="$DIR/KeyFlip/KeyFlip.entitlements"

if [[ ! -d "$APP" ]]; then
  echo "App not found: $APP"
  exit 1
fi

sign_adhoc() {
  echo "Ad-hoc подпись (без Apple Developer ID)..."
  codesign --force --deep --sign - --entitlements "$ENTITLEMENTS" --timestamp=none "$APP"
  codesign --verify --deep --strict "$APP"
}

sign_developer_id() {
  local identity="$1"
  echo "Подпись: $identity"
  codesign --force --deep \
    --sign "$identity" \
    --entitlements "$ENTITLEMENTS" \
    --options runtime \
    --timestamp \
    "$APP"
  codesign --verify --deep --strict "$APP"
  spctl --assess --type execute -v "$APP" || true
}

notarize() {
  local dmg="$1"
  echo "Нотаризация $dmg ..."
  xcrun notarytool submit "$dmg" \
    --apple-id "$APPLE_ID" \
    --password "$APPLE_APP_SPECIFIC_PASSWORD" \
    --team-id "$APPLE_TEAM_ID" \
    --wait
  xcrun stapler staple "$dmg"
  echo "Нотаризация завершена"
}

if [[ -n "${APPLE_CERTIFICATE_BASE64:-}" && -n "${APPLE_CERTIFICATE_PASSWORD:-}" ]]; then
  KEYCHAIN="${RUNNER_TEMP:-/tmp}/keyflip-signing.keychain-db"
  security delete-keychain "$KEYCHAIN" 2>/dev/null || true
  security create-keychain -p actions "$KEYCHAIN"
  security set-keychain-settings -lut 21600 "$KEYCHAIN"
  security unlock-keychain -p actions "$KEYCHAIN"
  echo "$APPLE_CERTIFICATE_BASE64" | base64 --decode > "${RUNNER_TEMP:-/tmp}/cert.p12"
  security import "${RUNNER_TEMP:-/tmp}/cert.p12" -k "$KEYCHAIN" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign -T /usr/bin/security
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k actions "$KEYCHAIN"
  security list-keychains -d user -s "$KEYCHAIN" login.keychain-db

  IDENTITY="${APPLE_SIGNING_IDENTITY:-Developer ID Application}"
  sign_developer_id "$IDENTITY"
elif [[ -n "${APPLE_SIGNING_IDENTITY:-}" ]]; then
  sign_developer_id "$APPLE_SIGNING_IDENTITY"
else
  sign_adhoc
fi
