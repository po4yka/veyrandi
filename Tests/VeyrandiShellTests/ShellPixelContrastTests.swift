import Testing

/// Synthetic colors qualify source sampling; installed-app pixels still require their own complete native checks.
@Suite("Original native pixel contrast sampling")
struct ShellPixelContrastTests {
    private let width = 30
    private let height = 20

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
