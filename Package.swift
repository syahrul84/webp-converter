// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WebPConverter",
    platforms: [.macOS(.v14)],
    dependencies: [
        // Google's libwebp, compiled from source — used for WebP *encoding*.
        // (macOS ImageIO can decode WebP natively but cannot encode it.)
        .package(url: "https://github.com/SDWebImage/libwebp-Xcode.git", from: "1.5.0"),
    ],
    targets: [
        .executableTarget(
            name: "WebPConverter",
            dependencies: [
                .product(name: "libwebp", package: "libwebp-Xcode"),
            ],
            path: "Sources/WebPConverter"
        ),
    ]
)
