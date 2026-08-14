#!/bin/bash
# Builds Resources/AppIcon.icns from the Swift drawing script.
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

swift scripts/make_icon.swift "$TMP/icon_1024.png"

ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
for entry in "16 icon_16x16.png" "32 icon_16x16@2x.png" "32 icon_32x32.png" "64 icon_32x32@2x.png" \
             "128 icon_128x128.png" "256 icon_128x128@2x.png" "256 icon_256x256.png" "512 icon_256x256@2x.png" \
             "512 icon_512x512.png" "1024 icon_512x512@2x.png"; do
  px="${entry%% *}"
  name="${entry#* }"
  sips -z "$px" "$px" "$TMP/icon_1024.png" --out "$ICONSET/$name" >/dev/null
done

iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
echo "wrote Resources/AppIcon.icns"
