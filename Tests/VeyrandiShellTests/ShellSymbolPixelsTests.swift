import CoreGraphics
import Foundation
import Testing

/// Synthetic raster checks qualify the helper, not the appearance of a live native control.
@Suite("Synthetic native symbol masks")
struct ShellSymbolPixelsTests {
    private let width = 32
    private let height = 24

    @Test("Pale glass fragments stay outside the dark symbol mask")
    func glassFragments() throws {
        let glyph = CGRect(x: 12, y: 6, width: 5, height: 12)
        let fragments = [CGRect(x: 3, y: 3, width: 4, height: 6), CGRect(x: 22, y: 13, width: 5, height: 5)]
        let source = try raster { pixelX, pixelY in
            if glyph.contains(CGPoint(x: pixelX, y: pixelY)) { return (25, 25, 25) }
            if fragments[0].contains(CGPoint(x: pixelX, y: pixelY)) { return (246, 246, 246) }
            if fragments[1].contains(CGPoint(x: pixelX, y: pixelY)) { return (251, 251, 251) }
            return (255, 255, 255)
        }
        try expectMask(source, blackRegions: [glyph])
    }

    @Test("The sampled-core diagnostic excludes gray fragments from underlying glass content")
    func sampledCoreExcludesUnderlyingGrayFragments() throws {
        let core = CGRect(x: 12, y: 6, width: 5, height: 12)
        let fragments = [CGRect(x: 3, y: 3, width: 4, height: 6), CGRect(x: 22, y: 13, width: 5, height: 5)]
        let source = try raster { pixelX, pixelY in
            let point = CGPoint(x: pixelX, y: pixelY)
            if core.contains(point) { return (25, 25, 28) }
            if fragments[0].contains(point) { return (166, 166, 169) }
            if fragments[1].contains(point) { return (190, 190, 193) }
            return (255, 255, 255)
        }
        let original = try pixels(source)
        try expectMask(source, blackRegions: [core])
        #expect(try pixels(source) == original)
    }

    @Test("Faint gray ink is selected without changing its original colors")
    func faintGrayInk() throws {
        let glyph = CGRect(x: 12, y: 6, width: 5, height: 12)
        let source = try raster { pixelX, pixelY in
            glyph.contains(CGPoint(x: pixelX, y: pixelY)) ? (190, 190, 190) : (255, 255, 255)
        }
        let original = try pixels(source)
        try expectMask(source, blackRegions: [glyph])
        #expect(try pixels(source) == original)
        let index = (8 * width + 14) * 4
        #expect(Array(original[index..<(index + 4)]) == [190, 190, 190, 255])
    }

    @Test("Blue ink is detected even when its blue channel matches the background")
    func coloredInk() throws {
        let glyph = CGRect(x: 12, y: 6, width: 5, height: 12)
        let source = try raster { pixelX, pixelY in
            glyph.contains(CGPoint(x: pixelX, y: pixelY)) ? (30, 100, 255) : (255, 255, 255)
        }
        try expectMask(source, blackRegions: [glyph])
    }

    @Test("Separate symbols retain a white gap and cannot become one component")
    func separateSymbols() throws {
        let glyphs = [CGRect(x: 6, y: 6, width: 5, height: 12), CGRect(x: 21, y: 6, width: 5, height: 12)]
        let source = try raster { pixelX, pixelY in
            glyphs.contains { $0.contains(CGPoint(x: pixelX, y: pixelY)) } ? (25, 25, 25) : (255, 255, 255)
        }
        try expectMask(source, blackRegions: glyphs)
    }

    @Test("The core diagnostic follows the larger faint group while complete-source contrast stays low")
    func mixedInkSourceRetained() throws {
        let dark = CGRect(x: 5, y: 8, width: 3, height: 4)
        let faint = CGRect(x: 21, y: 6, width: 5, height: 12)
        let source = try raster { pixelX, pixelY in
            let point = CGPoint(x: pixelX, y: pixelY)
            if dark.contains(point) { return (25, 25, 25) }
            if faint.contains(point) { return (240, 240, 240) }
            return (255, 255, 255)
        }
        let original = try pixels(source)
        try expectMask(source, blackRegions: [faint])
        let reading = try #require(ShellPixelContrast.read(rgba: original, width: width, height: height))
        #expect(reading.foregroundRGB == 0xF0F0F0)
        #expect(reading.ratio < 4.5)
        #expect(try pixels(source) == original)
        #expect(source.width == width && source.height == height)
        let index = (8 * width + 23) * 4
        #expect(Array(original[index..<(index + 4)]) == [240, 240, 240, 255])
    }

    @Test("Blank, translucent and insufficient identical cores cannot supply a diagnostic mask")
    func absentCoreFailsClosed() throws {
        let blank = try raster { _, _ in (255, 255, 255) }
        let translucent = try raster(alpha: 128) { _, _ in (25, 25, 25) }
        let short = CGRect(x: 12, y: 6, width: 1, height: 11)
        let insufficient = try raster { pixelX, pixelY in
            short.contains(CGPoint(x: pixelX, y: pixelY)) ? (25, 25, 25) : (255, 255, 255)
        }
        #expect(ShellSymbolPixels.mask(in: blank) == nil)
        #expect(ShellSymbolPixels.mask(in: translucent) == nil)
        #expect(ShellSymbolPixels.mask(in: insufficient) == nil)
    }

    private func expectMask(_ source: CGImage, blackRegions: [CGRect]) throws {
        let mask = try #require(ShellSymbolPixels.mask(in: source))
        #expect(mask.width == source.width)
        #expect(mask.height == source.height)
        let bytes = try pixels(mask)
        for pixelY in 0..<height {
            for pixelX in 0..<width {
                let black = blackRegions.contains { $0.contains(CGPoint(x: pixelX, y: pixelY)) }
                let value: UInt8 = black ? 0 : 255
                let index = (pixelY * width + pixelX) * 4
                #expect(Array(bytes[index..<(index + 4)]) == [value, value, value, 255])
            }
        }
    }

    private func raster(alpha: UInt8 = 255, _ color: (Int, Int) -> (UInt8, UInt8, UInt8)) throws -> CGImage {
        var bytes: [UInt8] = []
        for pixelY in 0..<height {
            for pixelX in 0..<width {
                let rgb = color(pixelX, pixelY)
                bytes.append(contentsOf: [rgb.0, rgb.1, rgb.2, alpha])
            }
        }
        let provider = try #require(CGDataProvider(data: Data(bytes) as CFData))
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        return try #require(
            CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: space,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
    }

    private func pixels(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8,
                bytesPerRow: image.width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }
}
