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
ln -sf /Applications "$STAGE/Applications"

DMG="$DIST/BOO.dmg"
rm -f "$DMG"
hdiutil create -volname "BOO" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
echo "Created $DMG"
ls -lh "$DMG"
