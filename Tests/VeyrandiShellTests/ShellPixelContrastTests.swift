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
