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

## Download

Grab the latest version from [Releases](https://github.com/syahrul84/webp-converter/releases),
unzip, and move **WebP Converter.app** to Applications.

## Build from source

Requires only Xcode Command Line Tools (no Xcode).

```bash
./build.sh install   # build + install to /Applications
./build.sh           # build only (output in ./build)
```

## Notes

- macOS ImageIO decodes WebP natively but cannot **encode** it — hence the bundled libwebp
  (via the `SDWebImage/libwebp-Xcode` Swift package, compiled from source).
- Animated GIFs convert first frame only.
