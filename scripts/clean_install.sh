#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> Quitting any running BOO…"
pkill -x BOO 2>/dev/null || true
sleep 0.5
pkill -9 -x BOO 2>/dev/null || true
sleep 0.2

echo "==> Removing ALL known BOO.app copies…"
rm -rf "/Applications/BOO.app"
rm -rf "$ROOT/dist/BOO.app"
rm -rf "$ROOT/dist/dmg-root"
rm -rf "$ROOT/dist/build/Build/Products/Release/BOO.app"
rm -rf "$ROOT/dist/build/Build/Products/Debug/BOO.app"
rm -rf "$HOME/Desktop/BOO.app" 2>/dev/null || true
rm -rf "$HOME/Downloads/BOO.app" 2>/dev/null || true
# Stale Xcode DerivedData copies that Launch Services sometimes prefers
find "$HOME/Library/Developer/Xcode/DerivedData" -maxdepth 3 -type d -name "BOO.app" -exec rm -rf {} + 2>/dev/null || true

echo "==> Building Release + DMG…"
"$ROOT/scripts/package_dmg.sh"

echo "==> Installing to /Applications…"
cp -R "$ROOT/dist/build/Build/Products/Release/BOO.app" /Applications/BOO.app
cp -R /Applications/BOO.app "$ROOT/dist/BOO.app"

echo "==> Refreshing Launch Services…"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/BOO.app || true
# Unregister stale paths if still indexed
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u \
  "$HOME/Library/Developer/Xcode/DerivedData" 2>/dev/null || true

# Drop cached icons so the new app icon shows in Finder, the Dock and the menu bar right away.
touch /Applications/BOO.app
killall iconservicesagent 2>/dev/null || true
killall Dock 2>/dev/null || true

VERSION=$(defaults read /Applications/BOO.app/Contents/Info CFBundleShortVersionString 2>/dev/null || echo "?")
BUILD=$(defaults read /Applications/BOO.app/Contents/Info CFBundleVersion 2>/dev/null || echo "?")
echo "==> Installed BOO $VERSION ($BUILD) at /Applications/BOO.app"

echo "==> Launching…"
open /Applications/BOO.app
echo "Done. Confirm Settings → Support/About shows version $VERSION build $BUILD."
