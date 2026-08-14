# WebP Converter

A native macOS app (SwiftUI) that converts images to WebP locally.
(Viewing WebP is left to Preview, which handles it natively.)

![Converter window](screenshots/converter.png)

## Features

- Drag & drop files or whole folders (PNG, JPEG, HEIC, TIFF, GIF, BMP, …) → WebP.
- Quality slider (1–100) or lossless mode; save next to originals or into a chosen folder.
- Never overwrites — collisions get `-1`, `-2`, … suffixes. Shows size savings per file.
- Built-in updater: checks GitHub Releases (automatically or via **Check for Updates…**),
  downloads the new version, and relaunches — no reinstall dance.
- **CLI bonus**: `WebPConverter --convert input.png [output.webp] [quality|lossless]`
- 100% local conversion. Encoding uses Google's libwebp compiled into the app.

<img src="screenshots/about.png" width="360" alt="About window">

If this app saves you time, you can [send me a tip on Ko-fi](https://ko-fi.com/syahrul84) ☕

## Build & install

Requires only Xcode Command Line Tools (no Xcode).

```bash
./build.sh install   # build + install to /Applications
./build.sh           # build only (output in ./build)
```

## Releasing (Developer ID + notarization)

One-time setup:

1. Enroll in the [Apple Developer Program](https://developer.apple.com/programs/) ($99/year).
2. In Xcode (or the developer portal), create a **Developer ID Application** certificate
   and make sure it's in your login keychain.
3. Create an [app-specific password](https://appleid.apple.com) for notarization, then:
   ```bash
   xcrun notarytool store-credentials notary --apple-id YOUR_APPLE_ID --team-id YOUR_TEAM_ID --password APP_SPECIFIC_PASSWORD
   ```

Then each release is one command:

```bash
./release.sh 1.0 publish   # sign + notarize + staple + zip + GitHub release
```

Users can download the zip from GitHub Releases and run the app directly — no
Gatekeeper warnings, no right-click-open dance.

## Notes

- macOS ImageIO decodes WebP natively but cannot **encode** it — hence the bundled libwebp
  (via the `SDWebImage/libwebp-Xcode` Swift package, compiled from source).
- Animated GIFs convert first frame only.
- The app is ad-hoc signed; fine for personal use, needs a Developer ID for distribution.
