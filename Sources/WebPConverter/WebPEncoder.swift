import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import libwebp

enum WebPEncoderError: LocalizedError {
    case unreadableImage
    case drawFailed
    case encodeFailed

    var errorDescription: String? {
        switch self {
        case .unreadableImage: return "The file could not be read as an image."
        case .drawFailed: return "The image could not be rasterized."
        case .encodeFailed: return "WebP encoding failed."
        }
    }
}

enum WebPEncoder {

    /// Encodes any ImageIO-readable image file (PNG, JPEG, HEIC, TIFF, GIF, BMP, …) to WebP data.
    static func encodeFile(at url: URL, quality: Float, lossless: Bool) throws -> Data {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw WebPEncoderError.unreadableImage
        }

        // Decode at full size with EXIF orientation applied.
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = (props?[kCGImagePropertyPixelWidth] as? Int) ?? 0
        let height = (props?[kCGImagePropertyPixelHeight] as? Int) ?? 0
        let maxSide = max(width, height, 1)

        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw WebPEncoderError.unreadableImage
        }
        return try encode(image, quality: quality, lossless: lossless)
    }

    /// Encodes a CGImage to WebP data using libwebp.
    static func encode(_ image: CGImage, quality: Float, lossless: Bool) throws -> Data {
        let width = image.width
        let height = image.height
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: &pixels,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { throw WebPEncoderError.drawFailed }

        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        // CGContext gives premultiplied alpha; WebP expects straight alpha.
        let alphaInfo = image.alphaInfo
        let hasAlpha = !(alphaInfo == .none || alphaInfo == .noneSkipLast || alphaInfo == .noneSkipFirst)
        if hasAlpha {
            for i in stride(from: 0, to: pixels.count, by: 4) {
                let a = pixels[i + 3]
                if a != 0 && a != 255 {
                    let alpha = UInt32(a)
                    pixels[i]     = UInt8(min(255, UInt32(pixels[i])     * 255 / alpha))
                    pixels[i + 1] = UInt8(min(255, UInt32(pixels[i + 1]) * 255 / alpha))
                    pixels[i + 2] = UInt8(min(255, UInt32(pixels[i + 2]) * 255 / alpha))
                }
            }
        }

        var output: UnsafeMutablePointer<UInt8>? = nil
        let byteCount: Int = pixels.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress else { return 0 }
            if lossless {
                return WebPEncodeLosslessRGBA(base, Int32(width), Int32(height), Int32(bytesPerRow), &output)
            } else {
                return WebPEncodeRGBA(base, Int32(width), Int32(height), Int32(bytesPerRow), quality, &output)
            }
        }

        guard byteCount > 0, let bytes = output else {
            if let bytes = output { WebPFree(bytes) }
            throw WebPEncoderError.encodeFailed
        }
        let data = Data(bytes: bytes, count: byteCount)
        WebPFree(bytes)
        return data
    }
}
