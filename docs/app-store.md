# Mac App Store: WebP Converter

| Field | Value |
|---|---|
| Store name | WebP Converter by GIN Labs ("WebP Converter" was taken) |
| App Store Connect app ID | 6832190915 |
| Bundle ID | com.ginlabs.webpconverter |
| SKU | webpconverter-mac |
| Version | 1.1 (build 1), macOS 14+, universal |
| Category | Photo & Video, secondary Graphics & Design |
| Price | Free, all 175 regions |
| Age rating | 4+ |
| Privacy | Data Not Collected |
| Privacy / support URL | https://syahrul84.github.io/ginlabs/webp-converter/privacy/ |
| Release | Manual |

Screenshots: `docs/app-store-screenshots/` (2880 × 1800), made from the real app window
rendered offscreen with sample files.

**Subtitle**
> Smaller images, 100% on Mac

**Promotional text**
> Drop in images or whole folders and get small, sharp WebP files in seconds. Everything happens on your Mac: nothing is uploaded, originals are never touched.

**Keywords**
> webp,image,convert,compress,png,jpeg,jpg,heic,batch,optimize,photo,web,converter,lossless,smaller

**Description**
> WebP Converter turns your images into WebP, the modern format that keeps photos sharp at a fraction of the size. Perfect for websites, blogs, online shops and anyone tired of huge image files.
>
> SIMPLE
> • Drag and drop images or whole folders, or choose files
> • Converts PNG, JPEG, HEIC, TIFF, GIF, BMP and more
> • Convert a whole batch with one click
>
> SMALLER FILES
> • Quality slider from 1 to 100, or lossless
> • See the size before and after, and how much smaller each image got
> • Show any result in Finder with one click
>
> SAFE
> • Your originals are never changed or overwritten
> • Name clashes get -1, -2 and so on instead of replacing files
> • Save next to the originals, or in a folder you choose
>
> PRIVATE
> • 100% on your Mac, using Google's libwebp encoder built into the app
> • No account, no internet, no ads, no tracking
>
> Runs natively on Apple silicon and Intel Macs.

**Notes for the reviewer**
> WebP Converter converts images to WebP on the Mac. No account or sign-in is needed, and it makes no network connections.
>
> To try it: drag a few PNG or JPEG images (or a folder) onto the window, or click Choose Files, then click Convert to WebP. The .webp files are saved next to the originals. If the dropped images' folder hasn't been granted to the sandboxed app yet, macOS shows a folder panel already pointing at it; click Allow. Alternatively, choose a save folder from the Save menu at the bottom right.
>
> Encoding uses Google's libwebp (BSD licence), compiled into the app.

## Building for the App Store

Open `WebPConverter.xcodeproj` (or `xcodebuild … archive`), then upload from Xcode:
Window → Organizer → Archives → Distribute App → App Store Connect.
`build.sh` still builds an unsandboxed local copy with SwiftPM.
