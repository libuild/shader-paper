import AppKit
import SwiftUI

// make-icon ARTWORK.png OUT.iconset
//
// Composes the app icon from square, full-bleed artwork: masked to the macOS
// icon body (824 of 1024 points, continuous corners) over the system's soft
// drop shadow, at every size iconutil expects. The artwork itself carries no
// mask or shadow, so it stays reusable.
@main struct MakeIcon {
    static func main() throws {
        let arguments = CommandLine.arguments
        guard arguments.count == 3 else {
            fputs("Usage: make-icon artwork.png out.iconset\n", stderr)
            exit(2)
        }
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: arguments[1]) as CFURL, nil),
              let artwork = CGImageSourceCreateImageAtIndex(source, 0, nil), artwork.width == artwork.height else {
            fputs("The icon artwork must be a square image\n", stderr)
            exit(1)
        }
        let output = URL(fileURLWithPath: arguments[2])
        try? FileManager.default.removeItem(at: output)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
            let pixels = points * scale
            let name = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
            try render(artwork, pixels: pixels).write(to: output.appendingPathComponent(name))
        }
    }

    static func render(_ artwork: CGImage, pixels: Int) throws -> Data {
        guard let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw CocoaError(.fileWriteUnknown)
        }
        // Work in the 1024-point icon grid whatever the output size.
        let unit = CGFloat(pixels) / 1024
        context.scaleBy(x: unit, y: unit)
        context.interpolationQuality = .high
        let body = CGRect(x: 100, y: 100, width: 824, height: 824)
        let shape = Path(roundedRect: body, cornerRadius: 185.4, style: .continuous).cgPath

        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -10 * unit), blur: 22 * unit,
                          color: CGColor(gray: 0, alpha: 0.30))
        context.addPath(shape)
        context.setFillColor(CGColor(gray: 0.15, alpha: 1))
        context.fillPath()
        context.restoreGState()

        context.addPath(shape)
        context.clip()
        context.draw(artwork, in: body)

        guard let image = context.makeImage(),
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return png
    }
}
