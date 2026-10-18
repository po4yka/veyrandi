import CoreGraphics
import Foundation

/// Test-only sampled-core geometry, not a complete semantic ink inventory. Measure the entire original raster.
enum ShellSymbolPixels {
    static func mask(in image: CGImage) -> CGImage? {
        guard image.width > 0, image.height > 0, image.width <= Int.max / image.height,
            image.width * image.height <= Int.max / 4,
            let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        let rendered = bytes.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: space, bitmapInfo: bitmapInfo)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard rendered,
            let core = ShellPixelContrast.corePixels(rgba: bytes, width: image.width, height: image.height)
        else { return nil }
        var mask = [UInt8](repeating: 255, count: bytes.count)
        for pixel in core.indices where core[pixel] {
            mask[pixel * 4] = 0; mask[pixel * 4 + 1] = 0; mask[pixel * 4 + 2] = 0
        }
        guard let provider = CGDataProvider(data: Data(mask) as CFData) else { return nil }
        return CGImage(
            width: image.width, height: image.height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: image.width * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
