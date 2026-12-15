#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "==> Quitting any running BOO…"
pkill -x BOO 2>/dev/null || true
sleep 0.5
pkill -9 -x BOO 2>/dev/null || true

echo "==> Removing old installs…"
rm -rf "/Applications/BOO.app"
rm -rf "$ROOT/dist/BOO.app"
rm -rf "$ROOT/dist/dmg-root"
# Stale launch services / local copies users may have opened
rm -rf "$HOME/Desktop/BOO.app" 2>/dev/null || true

echo "==> Building Release + DMG…"
"$ROOT/scripts/package_dmg.sh"

echo "==> Installing to /Applications…"
cp -R "$ROOT/dist/build/Build/Products/Release/BOO.app" /Applications/BOO.app
cp -R /Applications/BOO.app "$ROOT/dist/BOO.app"

echo "==> Refreshing Launch Services…"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/BOO.app || true

VERSION=$(defaults read /Applications/BOO.app/Contents/Info CFBundleShortVersionString 2>/dev/null || echo "?")
BUILD=$(defaults read /Applications/BOO.app/Contents/Info CFBundleVersion 2>/dev/null || echo "?")
echo "==> Installed BOO $VERSION ($BUILD) at /Applications/BOO.app"

echo "==> Launching…"
open /Applications/BOO.app
echo "Done. Confirm Settings → Support/About shows version $VERSION build $BUILD."
