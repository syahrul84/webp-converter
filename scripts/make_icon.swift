// Generates Resources/AppIcon.icns: a rounded-square gradient tile with "WEBP" wordmark.
// Run via scripts/make_icon.sh (needs sips + iconutil, both ship with macOS).
import AppKit
import Foundation

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let inset: CGFloat = size * 0.08
let rect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let path = NSBezierPath(roundedRect: rect, xRadius: size * 0.18, yRadius: size * 0.18)

let gradient = NSGradient(
    starting: NSColor(calibratedRed: 0.16, green: 0.55, blue: 0.42, alpha: 1),
    ending: NSColor(calibratedRed: 0.05, green: 0.32, blue: 0.55, alpha: 1)
)!
gradient.draw(in: path, angle: -60)

// Photo glyph: sun + mountains
NSColor(calibratedWhite: 1, alpha: 0.9).setStroke()
let photo = NSBezierPath(roundedRect: NSRect(x: size * 0.24, y: size * 0.40, width: size * 0.52, height: size * 0.36),
                         xRadius: size * 0.04, yRadius: size * 0.04)
photo.lineWidth = size * 0.028
photo.stroke()

let sun = NSBezierPath(ovalIn: NSRect(x: size * 0.33, y: size * 0.61, width: size * 0.09, height: size * 0.09))
NSColor(calibratedWhite: 1, alpha: 0.9).setFill()
sun.fill()

let mountains = NSBezierPath()
mountains.move(to: NSPoint(x: size * 0.27, y: size * 0.43))
mountains.line(to: NSPoint(x: size * 0.42, y: size * 0.60))
mountains.line(to: NSPoint(x: size * 0.52, y: size * 0.49))
mountains.line(to: NSPoint(x: size * 0.62, y: size * 0.63))
mountains.line(to: NSPoint(x: size * 0.73, y: size * 0.43))
mountains.lineWidth = size * 0.028
mountains.lineJoinStyle = .round
mountains.lineCapStyle = .round
mountains.stroke()

// Wordmark
let text = "WEBP" as NSString
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: size * 0.14, weight: .heavy),
    .foregroundColor: NSColor.white,
]
let textSize = text.size(withAttributes: attrs)
text.draw(at: NSPoint(x: (size - textSize.width) / 2, y: size * 0.155), withAttributes: attrs)

image.unlockFocus()

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:])
else { fatalError("render failed") }

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
try! png.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
