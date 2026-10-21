import CoreGraphics
import Testing

extension ShellPixelContrastTests {
    @Test(
        "A square continuous half-radius clip retains its central half at actual origins and scales",
        arguments: [
            CGRect(x: 0, y: 0, width: 44, height: 44),
            CGRect(x: -8, y: 13, width: 22, height: 22),
            CGRect(x: 16, y: 62, width: 88, height: 88),
            CGRect(x: 48, y: 186, width: 132, height: 132),
        ])
    func continuousClipInterior(bounds: CGRect) {
        let interior = ShellPixelContrast.clipInterior(
            bounds: bounds, radius: Double(bounds.width) / 2, curve: "continuous", maskedCorners: 15)
        #expect(
            interior
                == CGRect(
                    x: bounds.minX + bounds.width / 4, y: bounds.minY + bounds.height / 4,
                    width: bounds.width / 2, height: bounds.height / 2))
    }

    @Test("Zero-radius known clips retain their complete non-square bounds", arguments: ["circular", "continuous"])
    func rectangularClipInterior(curve: String) {
        let bounds = CGRect(x: -7, y: 12, width: 52, height: 18)
        for corners in [0, 1, 15] {
            #expect(
                ShellPixelContrast.clipInterior(bounds: bounds, radius: 0, curve: curve, maskedCorners: corners)
                    == bounds)
        }
    }

    @Test("Circular clips preserve the radius-half interior for partial corners and full capsules")
    func circularClipInterior() {
        let bounds = CGRect(x: 5, y: -9, width: 80, height: 24)
        for corners in [0, 1, 5, 15] {
            #expect(
                ShellPixelContrast.clipInterior(bounds: bounds, radius: 8, curve: "circular", maskedCorners: corners)
                    == CGRect(x: 9, y: -5, width: 72, height: 16))
            #expect(
                ShellPixelContrast.clipInterior(bounds: bounds, radius: 12, curve: "circular", maskedCorners: corners)
                    == CGRect(x: 11, y: -3, width: 68, height: 12))
        }
    }

    @Test("Unsupported continuous clip geometry cannot supply an interior")
    func unsupportedContinuousClip() {
        #expect(
            ShellPixelContrast.clipInterior(
                bounds: CGRect(x: 0, y: 0, width: 44, height: 42), radius: 21,
                curve: "continuous", maskedCorners: 15) == nil)
        let square = CGRect(x: 0, y: 0, width: 44, height: 44)
        #expect(
            ShellPixelContrast.clipInterior(bounds: square, radius: 21, curve: "continuous", maskedCorners: 15) == nil)
        for corners in [0, 1, 7, 14] {
            #expect(
                ShellPixelContrast.clipInterior(bounds: square, radius: 22, curve: "continuous", maskedCorners: corners)
                    == nil)
        }
    }

    @Test("Unknown clip curves, corner flags and invalid radii fail closed")
    func invalidClipProfile() {
        let bounds = CGRect(x: 0, y: 0, width: 44, height: 44)
        for radius in [-1, 23, Double.nan, Double.infinity, -Double.infinity] {
            #expect(
                ShellPixelContrast.clipInterior(bounds: bounds, radius: radius, curve: "circular", maskedCorners: 15)
                    == nil)
        }
        for corners in [-1, 16, Int.max] {
            #expect(
                ShellPixelContrast.clipInterior(bounds: bounds, radius: 0, curve: "circular", maskedCorners: corners)
                    == nil)
        }
        #expect(ShellPixelContrast.clipInterior(bounds: bounds, radius: 0, curve: "unknown", maskedCorners: 15) == nil)
    }

    @Test("Empty and nonfinite native clip bounds cannot qualify an interior")
    func invalidClipBounds() {
        let bounds: [CGRect] = [
            .null, .infinite, .zero,
            CGRect(x: 0, y: 0, width: 0, height: 44),
            CGRect(x: 0, y: 0, width: -44, height: 44),
            CGRect(x: 0, y: 0, width: 44, height: -44),
            CGRect(x: CGFloat.nan, y: 0, width: 44, height: 44),
            CGRect(x: 0, y: CGFloat.infinity, width: 44, height: 44),
            CGRect(x: 0, y: 0, width: CGFloat.nan, height: 44),
            CGRect(x: 0, y: 0, width: 44, height: CGFloat.infinity),
            CGRect(x: CGFloat.greatestFiniteMagnitude, y: 0, width: CGFloat.greatestFiniteMagnitude, height: 44),
        ]
        for rectangle in bounds {
            #expect(
                ShellPixelContrast.clipInterior(bounds: rectangle, radius: 0, curve: "circular", maskedCorners: 15)
                    == nil)
        }
    }
}

/// Synthetic colors qualify source sampling; installed-app pixels still require their own complete native checks.
@Suite("Original native pixel contrast sampling")
struct ShellPixelContrastTests {
    private let width = 30
    private let height = 20

    @Test("A single antialiased endpoint outside any actual ancestor clip rejects the whole glyph")
    func completeSupportClips() {
        var alpha = [UInt8](repeating: 0, count: 36)
        alpha[14] = 255; alpha[15] = 1
        let whole = CGRect(x: 0, y: 0, width: 6, height: 6)
        let clip = CGRect(x: 2, y: 2, width: 1, height: 1)
        #expect(
            !ShellPixelContrast.supportFits(
                alpha: alpha, width: 6, height: 6, scale: 1,
                safeFrames: [whole, clip]))
        alpha[15] = 0
        #expect(
            ShellPixelContrast.supportFits(
                alpha: alpha, width: 6, height: 6, scale: 1,
                safeFrames: [whole, clip]))
    }

    @Test("A support pixel's center inside a clip cannot conceal a clipped physical cell")
    func completePhysicalCell() {
        var alpha = [UInt8](repeating: 0, count: 36); alpha[14] = 255
        #expect(
            !ShellPixelContrast.supportFits(
                alpha: alpha, width: 6, height: 6, scale: 3,
                safeFrames: [CGRect(x: 0.8, y: 0.8, width: 1, height: 1)]))
        #expect(
            ShellPixelContrast.supportFits(
                alpha: alpha, width: 6, height: 6, scale: 3,
                safeFrames: [CGRect(x: 0, y: 0, width: 2, height: 2)]))
    }

    @Test("Missing support, clipping geometry or physical scale cannot qualify coverage")
    func missingSupportGeometry() {
        let alpha = [UInt8](repeating: 0, count: 36)
        let frames = [CGRect(x: 0, y: 0, width: 6, height: 6)]
        #expect(!ShellPixelContrast.supportFits(alpha: alpha, width: 6, height: 6, scale: 1, safeFrames: frames))
        #expect(!ShellPixelContrast.supportFits(alpha: [255], width: 6, height: 6, scale: 1, safeFrames: frames))
        #expect(!ShellPixelContrast.supportFits(alpha: [255], width: 1, height: 1, scale: 1, safeFrames: []))
        #expect(!ShellPixelContrast.supportFits(alpha: [255], width: 1, height: 1, scale: .nan, safeFrames: frames))
        #expect(!ShellPixelContrast.supportFits(alpha: [255], width: 1, height: 1, scale: 0, safeFrames: frames))
        #expect(
            !ShellPixelContrast.supportFits(
                alpha: [255], width: 1, height: 1, scale: 1,
                safeFrames: [CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 1)]))
    }

    @Test(
        "Both original ink polarities preserve exact ratios and the unchanged contrast floor",
        arguments: [
            (background: 0xFFFFFF, foreground: 0x000000, ratio: 21.0),
            (background: 0x000000, foreground: 0xFFFFFF, ratio: 21.0),
            (background: 0x808080, foreground: 0x606060, ratio: 1.5922587103647814),
            (background: 0x606060, foreground: 0x808080, ratio: 1.5922587103647814),
        ])
    func oppositeInkPolarities(pair: (background: Int, foreground: Int, ratio: Double)) throws {
        let reading = try #require(
            ShellPixelContrast.read(
                rgba: pixels([(pair.foreground, 24)], background: pair.background), width: width, height: height))
        #expect(reading.backgroundRGB == pair.background)
        #expect(reading.foregroundRGB == pair.foreground)
        #expect(abs(reading.ratio - pair.ratio) < 0.000000000001)
        #expect(reading.flatCoreCount == 24 && reading.foregroundGroupCount == 24)
        #expect((reading.ratio >= 4.5) == (pair.ratio == 21))
    }

    @Test("A faint dominant region near one tied canvas cannot be discarded for smaller white ink")
    func ambiguousFaintInk() throws {
        let source = modalBorder([0x000000, 0x202020], in: pixels([(0x404040, 60), (0xFFFFFF, 12)], background: 0))
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0x404040 && reading.backgroundRGB == 0x202020)
        #expect(reading.flatCoreCount == 60 && reading.foregroundGroupCount == 60)
        #expect(abs(reading.ratio - 1.5714372812515416) < 0.000000000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("Bright ink uses the lighter of tied dark canvases regardless of border order")
    func brightInkCanvasTie() throws {
        let colors = [0x000000, 0x202020]
        let source = pixels([(0xFFFFFF, 24)], background: 0)
        let first = try #require(
            ShellPixelContrast.read(rgba: modalBorder(colors, in: source), width: width, height: height))
        let second = try #require(
            ShellPixelContrast.read(
                rgba: modalBorder(Array(colors.reversed()), in: source), width: width, height: height))
        #expect(first == second)
        #expect(first.foregroundRGB == 0xFFFFFF && first.backgroundRGB == 0x202020)
        #expect(abs(first.ratio - 16.29325535858735) < 0.000000000001)
    }

    @Test("A middle-luminance canvas can supply the weakest pair among three tied canvases")
    func intermediateCanvas() throws {
        let source = modalBorder([0x000000, 0x404040, 0xFFFFFF], in: pixels([(0x606060, 24)], background: 0))
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0x606060 && reading.backgroundRGB == 0x404040)
        #expect(abs(reading.ratio - 1.648776150671185) < 0.000000000001)
    }

    @Test(
        "The weakest original canvas can be below, above or between the ink luminance",
        arguments: [
            (ink: 0x101010, canvas: 0x000000, ratio: 1.1036303340467677),
            (ink: 0x202020, canvas: 0x000000, ratio: 1.2888768719218509),
            (ink: 0x303030, canvas: 0x404040, ratio: 1.272919656616147),
            (ink: 0x606060, canvas: 0x404040, ratio: 1.648776150671185),
            (ink: 0xF0F0F0, canvas: 0xFFFFFF, ratio: 1.139610887040401),
        ])
    func neighboringOriginalCanvases(pair: (ink: Int, canvas: Int, ratio: Double)) throws {
        let source = modalBorder([0x000000, 0x404040, 0xFFFFFF], in: pixels([(pair.ink, 24)], background: 0))
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == pair.ink && reading.backgroundRGB == pair.canvas)
        #expect(abs(reading.ratio - pair.ratio) < 0.000000000001)
    }

    @Test(
        "Equal-size original groups choose the weaker contrast in either polarity",
        arguments: [
            (background: 0x202020, foreground: 0x808080, ratio: 4.125460017254764),
            (background: 0x646464, foreground: 0x000000, ratio: 3.548753608712949),
        ])
    func symmetricForegroundTie(pair: (background: Int, foreground: Int, ratio: Double)) throws {
        let groups = [(pair.foreground, 12), (0xFFFFFF, 12)]
        let first = try #require(
            ShellPixelContrast.read(rgba: pixels(groups, background: pair.background), width: width, height: height))
        let second = try #require(
            ShellPixelContrast.read(
                rgba: pixels(Array(groups.reversed()), background: pair.background), width: width, height: height))
        #expect(first == second && first.foregroundRGB == pair.foreground)
        #expect(abs(first.ratio - pair.ratio) < 0.000000000001)
        #expect(first.ratio < 4.5)
    }

    @Test("One weaker original RGB in the winning bright bin participates despite a larger brighter core")
    func worstBrightSourceColor() throws {
        let source = pixels([(0xE0E0E1, 30), (0xE0E0E0, 1)], background: 0)
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0xE0E0E0 && reading.backgroundRGB == 0)
        #expect(reading.flatCoreCount == 30 && reading.foregroundGroupCount == 31)
        #expect(abs(reading.ratio - 15.908084190807749) < 0.000000000001)
    }

    @Test("A larger faint bright region cannot be replaced by a smaller white core")
    func faintBrightDominantInk() throws {
        let source = pixels([(0x808080, 60), (0xFFFFFF, 12)], background: 0x606060)
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0x808080 && reading.foregroundGroupCount == 60)
        #expect(abs(reading.ratio - 1.5922587103647001) < 0.000000000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("Dark canvases retain blank, opaque-core and identical-core requirements")
    func insufficientBrightInk() {
        #expect(ShellPixelContrast.read(rgba: pixels([], background: 0), width: width, height: height) == nil)
        #expect(
            ShellPixelContrast.read(
                rgba: pixels([(0xFFFFFF, 11)], background: 0), width: width, height: height) == nil)
        var source = pixels([(0xFFFFFF, 24)], background: 0)
        for offset in 11..<24 { source[((3 + offset / 24) * width + 3 + offset % 24) * 4 + 3] = 254 }
        #expect(ShellPixelContrast.read(rgba: source, width: width, height: height) == nil)
        let distinct = (230...245).map { (0xFFFF00 | $0, 1) }
        #expect(ShellPixelContrast.read(rgba: pixels(distinct, background: 0), width: width, height: height) == nil)
    }

    private func modalBorder(_ colors: [Int], in source: [UInt8]) -> [UInt8] {
        var result = source
        let border = (0..<(width * height)).filter {
            $0 % width == 0 || $0 % width == width - 1 || $0 / width == 0 || $0 / width == height - 1
        }
        for (offset, pixel) in border.enumerated() { set(colors[offset % colors.count], at: pixel, in: &result) }
        return result
    }

    @Test("Nearby dark source colors beat a larger single pale glass bucket")
    func splitOriginalInk() throws {
        let source = pixels([(0x18181C, 20), (0x19191D, 20), (0x19191C, 20), (0xF4F4F8, 35)], background: 0xFAFAFE)
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundGroupCount == 60)
        #expect(reading.flatCoreCount == 20)
        #expect(reading.backgroundRGB == 0xFAFAFE)
        #expect(reading.foregroundRGB == 0x19191D)
        #expect(reading.ratio > 16 && reading.ratio < 17)
    }

    @Test("Faint original ink remains below the unchanged text floor")
    func faintOriginalInk() throws {
        let source = pixels([(0xBEBEBE, 60)])
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0xBEBEBE)
        #expect(abs(reading.ratio - 1.7807433098747198) < 0.0000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("A small black core cannot replace a larger faint source region")
    func mixedOriginalInk() throws {
        let source = pixels([(0xF0F0F0, 60), (0x191919, 12)])
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0xF0F0F0)
        #expect(reading.flatCoreCount == 60)
        #expect(abs(reading.ratio - 1.0918268432718339) < 0.0000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("A larger dark region cannot conceal faint original glyph pixels")
    func faintMinorityOriginalInk() throws {
        let source = pixels([(0x191919, 60), (0xF0F0F0, 12)])
        // Membership is supplied independently; the text sampler cannot distinguish faint ink from glass.
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(72)))
        #expect(reading.foregroundRGB == 0xF0F0F0)
        #expect(abs(reading.ratio - 1.0918268432718339) < 0.0000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("Blank and insufficient identical source cores cannot supply contrast")
    func insufficientOriginalInk() {
        #expect(ShellPixelContrast.read(rgba: pixels([]), width: width, height: height) == nil)
        #expect(ShellPixelContrast.read(rgba: pixels([(0x191919, 11)]), width: width, height: height) == nil)
        let differentColors = (20...35).map { (0x181800 | $0, 1) }
        #expect(ShellPixelContrast.read(rgba: pixels(differentColors), width: width, height: height) == nil)
    }

    @Test("Translucent samples cannot complete an opaque identical core")
    func translucentCore() {
        var source = pixels([(0x191919, 60)])
        for offset in 11..<60 {
            let pixel = (3 + offset / 24) * width + 3 + offset % 24
            source[pixel * 4 + 3] = 254
        }
        #expect(ShellPixelContrast.read(rgba: source, width: width, height: height) == nil)
    }

    @Test("Tied groups choose the weaker actual foreground regardless of source order")
    func foregroundTie() throws {
        let groups = [(0x191919, 12), (0xBEBEBE, 12)]
        let first = try #require(ShellPixelContrast.read(rgba: pixels(groups), width: width, height: height))
        let second = try #require(
            ShellPixelContrast.read(rgba: pixels(Array(groups.reversed())), width: width, height: height))
        #expect(first == second)
        #expect(first.foregroundRGB == 0xBEBEBE)
        #expect(first.ratio < 4.5)
    }

    @Test("Every color in the winning group contributes its actual worst contrast")
    func worstActualSourceColor() throws {
        let source = pixels([(0x19191D, 30), (0x1C1C1F, 1)])
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.foregroundRGB == 0x1C1C1F)
        #expect(reading.flatCoreCount == 30)
        #expect(reading.foregroundGroupCount == 31)
        #expect(reading.ratio > 16 && reading.ratio < 16.4)
    }

    @Test("Tied original border samples choose the darker background deterministically")
    func backgroundTie() throws {
        var source = pixels([(0x191919, 24)])
        let border = (0..<(width * height)).filter {
            $0 % width == 0 || $0 % width == width - 1 || $0 / width == 0 || $0 / width == height - 1
        }
        #expect(border.count.isMultiple(of: 2))
        for (offset, pixel) in border.enumerated() {
            set(offset.isMultiple(of: 2) ? 0xF0F0F0 : 0xFAFAFA, at: pixel, in: &source)
        }
        let reading = try #require(ShellPixelContrast.read(rgba: source, width: width, height: height))
        #expect(reading.backgroundRGB == 0xF0F0F0)
        #expect(reading.ratio > 15 && reading.ratio < 16)
        for pixel in border { set(source[pixel * 4] == 240 ? 0xFAFAFA : 0xF0F0F0, at: pixel, in: &source) }
        #expect(ShellPixelContrast.read(rgba: source, width: width, height: height) == reading)
    }

    @Test("Invalid raster dimensions or incomplete bytes cannot supply a reading")
    func invalidRaster() {
        #expect(ShellPixelContrast.read(rgba: [], width: 0, height: height) == nil)
        #expect(ShellPixelContrast.read(rgba: [], width: width, height: -1) == nil)
        #expect(ShellPixelContrast.read(rgba: [], width: Int.max, height: height) == nil)
        #expect(ShellPixelContrast.read(rgba: [0, 0, 0, 255], width: width, height: height) == nil)
    }

    private func pixels(_ groups: [(rgb: Int, count: Int)], background: Int = 0xFAFAFA) -> [UInt8] {
        var result = [UInt8](repeating: 255, count: width * height * 4)
        for pixel in 0..<(width * height) { set(background, at: pixel, in: &result) }
        var offset = 0
        for group in groups {
            for _ in 0..<group.count {
                set(group.rgb, at: (3 + offset / 24) * width + 3 + offset % 24, in: &result)
                offset += 1
            }
        }
        return result
    }

    private func set(_ rgb: Int, at pixel: Int, in bytes: inout [UInt8]) {
        bytes[pixel * 4] = UInt8((rgb >> 16) & 255)
        bytes[pixel * 4 + 1] = UInt8((rgb >> 8) & 255)
        bytes[pixel * 4 + 2] = UInt8(rgb & 255)
    }
}

extension ShellPixelContrastTests {
    @Test("One weak full-coverage pixel participates even outside the larger dark region")
    func singleWeakGlyphPixel() throws {
        var source = pixels([(0x191919, 60)])
        var alpha = glyphAlpha(60)
        let weak = 15 * width + 24
        set(0xF0F0F0, at: weak, in: &source)
        alpha[weak] = 255
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: alpha))
        #expect(reading.foregroundRGB == 0xF0F0F0 && reading.foregroundIndex == weak)
        #expect(reading.fullCoverageCount == 61 && reading.flatCoreCount == 60)
        #expect(abs(reading.ratio - 1.0918268432718339) < 0.0000001)
        #expect(reading.ratio < 4.5)
    }

    @Test("Every diagonal canvas neighbor of antialiased support participates")
    func antialiasedDiagonalCanvas() throws {
        var source = pixels([(0x191919, 12)])
        var alpha = glyphAlpha(12)
        let partial = 3 * width + 15, diagonal = 4 * width + 16
        alpha[partial] = 128
        set(0x8A8A8A, at: partial, in: &source)
        set(0x191919, at: diagonal, in: &source)
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: alpha))
        #expect(reading.ratio == 1)
        #expect(reading.backgroundRGB == 0x191919 && reading.backgroundIndex == diagonal)
        #expect(reading.supportCount == 13 && reading.fullCoverageCount == 12 && reading.canvasCount == 32)
    }

    @Test("A supplied complete glyph over blank original pixels reports the actual contrast of one")
    func blankSuppliedGlyph() throws {
        let source = pixels([])
        let first = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(12)))
        let second = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(12)))
        #expect(first == second)
        #expect(first.ratio == 1 && first.foregroundRGB == 0xFAFAFA && first.backgroundRGB == 0xFAFAFA)
        #expect(first.foregroundIndex == 3 * width + 3 && first.backgroundIndex == 2 * width + 2)
    }

    @Test("The weakest pair includes a minority foreground color and minority canvas color")
    func allOriginalGlyphCanvasColors() throws {
        var source = pixels([(0x191919, 12), (0x323232, 1)])
        let canvas = 2 * width + 2
        set(0x646464, at: canvas, in: &source)
        // Unrelated background pixels cannot replace the measured neighboring canvas.
        set(0x323232, at: 0, in: &source)
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(13)))
        #expect(reading.foregroundRGB == 0x323232 && reading.foregroundIndex == 3 * width + 15)
        #expect(reading.backgroundRGB == 0x646464 && reading.backgroundIndex == canvas)
        #expect(reading.flatCoreCount == 12 && reading.ratio < 4.5)
    }

    @Test(
        "Interleaved source luminances retain either the lower or upper neighboring canvas",
        arguments: [
            (0x808080, 0xC8C8C8, 0x646464, 63, 1.4983316929141257),
            (0xA0A0A0, 0xAAAAAA, 0xAAAAAA, 64, 1.1256315935356607),
        ])
    func interleavedGlyphCanvas(
        foreground: Int, upperCanvas: Int, expectedCanvas: Int, expectedCanvasIndex: Int, expectedRatio: Double
    ) throws {
        var source = pixels([(0x000000, 12), (foreground, 1)], background: 0x323232)
        set(0x646464, at: 2 * width + 3, in: &source)
        set(upperCanvas, at: 2 * width + 4, in: &source)
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(13)))
        #expect(reading.foregroundRGB == foreground && reading.foregroundIndex == 3 * width + 15)
        #expect(reading.backgroundRGB == expectedCanvas && reading.backgroundIndex == expectedCanvasIndex)
        #expect(reading.flatCoreCount == 12 && reading.fullCoverageCount == 13)
        // Fixed WCAG ratios for gray 128/100 and gray 160/170; black/50 has the higher ratio 1.6379206614602306.
        #expect(abs(reading.ratio - expectedRatio) < 0.0000001)
    }

    @Test("Equal contrast from different actual RGB pairs has a stable winner", arguments: [false, true])
    func suppliedGlyphPairTie(reversed: Bool) throws {
        let groups = [(0x191919, 12), (0xBEBEBE, 12)]
        var source = pixels(reversed ? Array(groups.reversed()) : groups)
        set(0x191919, at: 2 * width + 2, in: &source)
        set(0xBEBEBE, at: 2 * width + 3, in: &source)
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(24)))
        // Both 25/25 and 190/190 have exact ratio one; source order must not change the lower RGB pair.
        #expect(reading.ratio == 1 && reading.foregroundRGB == 0x191919 && reading.backgroundRGB == 0x191919)
        #expect(reading.foregroundIndex == 3 * width + (reversed ? 15 : 3))
        #expect(reading.backgroundIndex == 2 * width + 2)
        #expect(reading.flatCoreCount == 12 && reading.fullCoverageCount == 24)
    }

    @Test(
        "Supplied source colors retain their luminance without a dark-foreground assumption",
        arguments: [(0xFFFFFF, 0x000000, 21.0), (0xFF0000, 0xFFFFFF, 3.9984767707539985)])
    func suppliedColorContrast(foreground: Int, background: Int, expected: Double) throws {
        let source = pixels([(foreground, 12)], background: background)
        let reading = try #require(
            ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: glyphAlpha(12)))
        #expect(reading.foregroundRGB == foreground && reading.backgroundRGB == background)
        #expect(abs(reading.ratio - expected) < 0.0000001)
    }

    @Test("Supplied glyph coverage requires twelve identical original core colors")
    func suppliedGlyphCoreGuard() {
        let distinct = (20...35).map { (0x181800 | $0, 1) }
        #expect(
            ShellPixelContrast.readGlyph(
                rgba: pixels([(0x191919, 11)]), width: width, height: height, alpha: glyphAlpha(11))
                == nil)
        #expect(
            ShellPixelContrast.readGlyph(rgba: pixels(distinct), width: width, height: height, alpha: glyphAlpha(16))
                == nil)
        let partial = glyphAlpha(12).map { $0 == 255 ? UInt8(128) : 0 }
        #expect(ShellPixelContrast.readGlyph(rgba: pixels([]), width: width, height: height, alpha: partial) == nil)
    }

    @Test("Nonopaque core, antialiased support and neighboring canvas fail closed", arguments: [0, 1, 2])
    func nonopaqueSuppliedGlyph(part: Int) {
        var source = pixels([(0x191919, 12)])
        var alpha = glyphAlpha(12)
        let partial = 3 * width + 15
        alpha[partial] = 128
        let pixel = [3 * width + 3, partial, 4 * width + 16][part]
        source[pixel * 4 + 3] = 254
        #expect(ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: alpha) == nil)
    }

    @Test("Invalid or clipped supplied coverage cannot qualify a glyph")
    func invalidSuppliedGlyph() {
        let source = pixels([]), alpha = glyphAlpha(12)
        #expect(ShellPixelContrast.readGlyph(rgba: source, width: 0, height: height, alpha: alpha) == nil)
        #expect(ShellPixelContrast.readGlyph(rgba: source, width: width, height: -1, alpha: alpha) == nil)
        #expect(ShellPixelContrast.readGlyph(rgba: [], width: Int.max, height: height, alpha: []) == nil)
        #expect(ShellPixelContrast.readGlyph(rgba: [0, 0, 0, 255], width: width, height: height, alpha: alpha) == nil)
        #expect(ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: [255]) == nil)
        #expect(
            ShellPixelContrast.readGlyph(
                rgba: source, width: width, height: height, alpha: [UInt8](repeating: 0, count: width * height)) == nil)
        var clipped = alpha
        clipped[0] = 128
        #expect(ShellPixelContrast.readGlyph(rgba: source, width: width, height: height, alpha: clipped) == nil)
        #expect(
            ShellPixelContrast.readGlyph(
                rgba: source, width: width, height: height, alpha: [UInt8](repeating: 255, count: width * height))
                == nil)
    }

    private func glyphAlpha(_ count: Int) -> [UInt8] {
        var alpha = [UInt8](repeating: 0, count: width * height)
        for offset in 0..<count { alpha[(3 + offset / 24) * width + 3 + offset % 24] = 255 }
        return alpha
    }
}
