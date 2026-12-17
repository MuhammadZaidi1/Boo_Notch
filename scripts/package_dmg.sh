#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP_NAME="BOO"
BUILD_DIR="$DIST/build"
STAGE="$DIST/dmg-root"

rm -rf "$BUILD_DIR" "$STAGE"
mkdir -p "$BUILD_DIR" "$STAGE" "$DIST"

xcodebuild -project "$ROOT/BOO.xcodeproj" \
  -scheme BOO \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR" \
  -destination 'platform=macOS,arch=arm64' \
  ONLY_ACTIVE_ARCH=YES \
  ARCHS=arm64 \
  CODE_SIGN_IDENTITY="-" \
  AD_HOC_CODE_SIGNING_ALLOWED=YES \
  build

APP_SRC=$(find "$BUILD_DIR/Build/Products/Release" -name "BOO.app" -maxdepth 1 | head -1)
if [[ -z "$APP_SRC" ]]; then
  echo "BOO.app not found" >&2
  exit 1
fi

cp -R "$APP_SRC" "$STAGE/BOO.app"

# Ad-hoc signature (no Apple Developer ID). BOO has no nested frameworks or helpers,
# so a single signing pass on the app is enough; --deep is deliberately not used.
# The entitlements file keeps EventKit (Calendar/Reminders) working under the hardened runtime.
codesign --force --sign - --options runtime \
  --entitlements "$ROOT/BOO/Resources/BOO.entitlements" \
  "$STAGE/BOO.app"
codesign --verify --strict --verbose=2 "$STAGE/BOO.app"
codesign -dv --verbose=2 "$STAGE/BOO.app" 2>&1 | grep -E '^(Identifier|Signature)='

ln -sf /Applications "$STAGE/Applications"

DMG="$DIST/BOO.dmg"
rm -f "$DMG"
hdiutil create -volname "BOO" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
echo "Created $DMG"
ls -lh "$DMG"

# SHA-256 so users can confirm the download matches this build (see docs/INSTALL.md).
shasum -a 256 "$DMG" | awk '{print $1"  BOO.dmg"}' > "$DIST/BOO.dmg.sha256"
echo "Checksum written to $DIST/BOO.dmg.sha256"
cat "$DIST/BOO.dmg.sha256"
