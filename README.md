# WebP Converter

A native macOS app (SwiftUI) that converts images to WebP locally.
(Viewing WebP is left to Preview, which handles it natively.)

![Converter window](docs/app-store-screenshots/02-smaller.png)

## Features

- Drag & drop files or whole folders (PNG, JPEG, HEIC, TIFF, GIF, BMP, …) → WebP.
- Quality slider (1–100) or lossless mode; save next to originals or into a chosen folder.
- Never overwrites — collisions get `-1`, `-2`, … suffixes. Shows size savings per file.
- 100% local conversion. Encoding uses Google's libwebp compiled into the app.
- **CLI bonus** (source builds): `WebPConverter --convert input.png [output.webp] [quality|lossless]`

## Download

WebP Converter is moving to the **Mac App Store** as *WebP Converter by GIN Labs*
(version 1.1, in review). Updates will come through the App Store from then on.

The older GitHub build (1.0) is still on the
[Releases](https://github.com/syahrul84/webp-converter/releases) page, but it won't get
further updates.

## Privacy

Nothing leaves your Mac: no account, no network, no analytics.
Policy: <https://syahrul84.github.io/ginlabs/webp-converter/privacy/>

## Build from source

App Store build (sandboxed, signed with the GIN Labs team): open
`WebPConverter.xcodeproj` in Xcode and archive. See [docs/app-store.md](docs/app-store.md).

Quick local build with the Command Line Tools only (not sandboxed):

```bash
./build.sh install   # build + install to /Applications
./build.sh           # build only (output in ./build)
```

## Notes

- macOS ImageIO decodes WebP natively but cannot **encode** it — hence the bundled libwebp
  (via the `SDWebImage/libwebp-Xcode` Swift package, compiled from source).
- Animated GIFs convert first frame only.
- In the sandboxed App Store build, saving next to a single dropped image asks once for
  permission to that folder; dropped folders and chosen save folders need no prompt.
