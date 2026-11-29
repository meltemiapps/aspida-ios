#!/usr/bin/env bash
# Build Aspida for iOS and upload it to TestFlight (internal testing).
# Runs on a Mac with Xcode 26, locally or in GitHub Actions.
#
# Required environment:
#   ASPIDA_TEAM_ID        Apple Developer Team ID (10 characters)
#   ASC_KEY_ID            App Store Connect API key ID
#   ASC_ISSUER_ID         App Store Connect API issuer ID
#   ASC_KEY_PATH          Path to the AuthKey_XXXX.p8 file
# Optional:
#   ASPIDA_BUNDLE_PREFIX  Bundle ID, e.g. com.yourname.aspida (default from Config/Shared.xcconfig)
#   BUILD_NUMBER          Defaults to a UTC timestamp, so every upload is unique

set -euo pipefail

: "${ASPIDA_TEAM_ID:?Set ASPIDA_TEAM_ID}"
: "${ASC_KEY_ID:?Set ASC_KEY_ID}"
: "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID}"
: "${ASC_KEY_PATH:?Set ASC_KEY_PATH}"
[[ -f "$ASC_KEY_PATH" ]] || { echo "API key not found at $ASC_KEY_PATH" >&2; exit 1; }

BUILD_NUMBER="${BUILD_NUMBER:-$(date -u +%Y%m%d%H%M)}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build"
cd "$ROOT"

command -v xcodegen >/dev/null || brew install xcodegen
command -v go >/dev/null || brew install go@1.20

AUTH=(
  -allowProvisioningUpdates
  -authenticationKeyPath "$ASC_KEY_PATH"
  -authenticationKeyID "$ASC_KEY_ID"
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"
)
OVERRIDES=(ASPIDA_TEAM_ID="$ASPIDA_TEAM_ID" ASPIDA_BUILD="$BUILD_NUMBER")
if [[ -n "${ASPIDA_BUNDLE_PREFIX:-}" ]]; then
  OVERRIDES+=(ASPIDA_BUNDLE_PREFIX="$ASPIDA_BUNDLE_PREFIX")
fi

echo "==> Fetching WireGuardKit"
bash scripts/bootstrap.sh

echo "==> Generating Xcode project"
xcodegen generate --quiet

echo "==> Resolving Swift packages (WireGuardKit)"
xcodebuild -resolvePackageDependencies -project Aspida.xcodeproj -scheme Aspida

echo "==> Archiving build ${BUILD_NUMBER}"
rm -rf "$BUILD_DIR"
xcodebuild archive \
  -project Aspida.xcodeproj \
  -scheme Aspida \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$BUILD_DIR/Aspida.xcarchive" \
  "${AUTH[@]}" \
  "${OVERRIDES[@]}"

echo "==> Uploading to App Store Connect"
sed "s/__TEAM_ID__/${ASPIDA_TEAM_ID}/" scripts/ExportOptions.plist > "$BUILD_DIR/ExportOptions.plist"
xcodebuild -exportArchive \
  -archivePath "$BUILD_DIR/Aspida.xcarchive" \
  -exportOptionsPlist "$BUILD_DIR/ExportOptions.plist" \
  -exportPath "$BUILD_DIR/export" \
  "${AUTH[@]}"

echo "==> Done. Build ${BUILD_NUMBER} is processing in App Store Connect and will appear in TestFlight shortly."
