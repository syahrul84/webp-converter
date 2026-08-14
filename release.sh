#!/bin/bash
# Builds a Developer ID–signed, notarized, Gatekeeper-ready release zip in ./dist,
# and optionally publishes it as a GitHub release.
#
# One-time setup (see README):
#   1. Enroll in the Apple Developer Program.
#   2. Create a "Developer ID Application" certificate and install it in your keychain.
#   3. Store notarization credentials:
#        xcrun notarytool store-credentials notary --apple-id you@example.com \
#          --team-id TEAMID --password <app-specific password>
#
# Usage:
#   ./release.sh 1.0            sign + notarize + staple + zip
#   ./release.sh 1.0 publish    …and create a GitHub release with the zip
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${1:?usage: ./release.sh <version> [publish]}"
IDENTITY="${SIGN_IDENTITY:-Developer ID Application}"
PROFILE="${NOTARY_PROFILE:-notary}"

# Fail early if no Developer ID certificate is installed.
if ! security find-identity -v -p codesigning | grep -q "Developer ID Application"; then
  echo "error: no 'Developer ID Application' certificate in your keychain." >&2
  echo "       Enroll at developer.apple.com, then create one via Xcode > Settings > Accounts." >&2
  exit 1
fi

./build.sh

APP="build/WebP Converter.app"

# Stamp the version into the bundle.
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"

echo "==> signing with '$IDENTITY' (hardened runtime)"
codesign --force --deep --options runtime --timestamp -s "$IDENTITY" "$APP"
codesign --verify --strict --verbose=2 "$APP"

mkdir -p dist
ZIP="dist/WebP-Converter-$VERSION.zip"
rm -f "$ZIP"
/usr/bin/ditto -c -k --keepParent "$APP" "$ZIP"

echo "==> notarizing (this can take a few minutes)"
xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait

echo "==> stapling notarization ticket"
xcrun stapler staple "$APP"

# Re-zip the stapled app — this is the file to distribute.
rm -f "$ZIP"
/usr/bin/ditto -c -k --keepParent "$APP" "$ZIP"

echo "==> release ready: $ZIP"
spctl --assess --type execute --verbose "$APP" || true

if [ "${2:-}" = "publish" ]; then
  echo "==> publishing GitHub release v$VERSION"
  gh release create "v$VERSION" "$ZIP" --title "v$VERSION" --generate-notes
fi
