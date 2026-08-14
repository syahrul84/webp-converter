#!/bin/bash
# Builds "WebP Converter.app" into ./build.
# Usage:
#   ./build.sh            build only
#   ./build.sh install    build + copy to /Applications + register the .webp file association
set -euo pipefail
cd "$(dirname "$0")"

echo "==> swift build (release)"
swift build -c release

APP="build/WebP Converter.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp ".build/release/WebPConverter" "$APP/Contents/MacOS/WebPConverter"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"

if [ ! -f "Resources/AppIcon.icns" ]; then
  echo "==> generating app icon"
  bash scripts/make_icon.sh
fi
cp "Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

echo "==> codesign (ad-hoc)"
codesign --force --deep -s - "$APP"

echo "==> built: $APP"

if [ "${1:-}" = "install" ]; then
  DEST="/Applications/WebP Converter.app"
  echo "==> installing to $DEST"
  rm -rf "$DEST"
  cp -R "$APP" "$DEST"

  echo "==> registering with Launch Services"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST"

  echo "==> done."
fi
