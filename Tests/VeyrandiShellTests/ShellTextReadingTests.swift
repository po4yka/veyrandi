import CoreGraphics
import Foundation
import ImageIO
import Testing

private func readingLines(_ text: [String]) -> [ShellTextReading.Line] {
    text.enumerated().map { index, value in
        .init(text: value, bounds: CGRect(x: 0.1, y: 0.8 - Double(index) * 0.15, width: 0.8, height: 0.1))
    }
}

@Suite("Native rendered-text completeness")
struct ShellTextReadingTests {
    @Test("Unrepresented native boundary drift remains inside the captured viewport", arguments: [CGFloat(2), 3])
    func observedBoundaryDrift(scale: CGFloat) {
        let field = CGRect(x: 94, y: 157.00000000000009, width: 686, height: 65)
        let viewport = CGRect(x: 0, y: 78, width: 874, height: 144)
        let keyboard = CGRect(x: 75, y: 222, width: 724, height: 177)
        #expect(!viewport.contains(field))
        #expect(field.intersects(keyboard))
        let pixels = ShellTextReading.pixelFrame(field, scale: scale)
        #expect(pixels == CGRect(x: 94 * scale, y: 157 * scale, width: 686 * scale, height: 65 * scale))
        #expect(ShellTextReading.pixelFrame(viewport, scale: scale).contains(pixels))
        #expect(!pixels.intersects(ShellTextReading.pixelFrame(keyboard, scale: scale)))
    }

    @Test("One actual pixel below the viewport remains an overlap", arguments: [CGFloat(2), 3])
    func onePixelOverflow(scale: CGFloat) {
        let field = CGRect(x: 94, y: 157, width: 686, height: 65 + 1 / scale)
        let viewport = ShellTextReading.pixelFrame(CGRect(x: 0, y: 78, width: 874, height: 144), scale: scale)
        let keyboard = ShellTextReading.pixelFrame(CGRect(x: 75, y: 222, width: 724, height: 177), scale: scale)
        let pixels = ShellTextReading.pixelFrame(field, scale: scale)
        #expect(pixels.maxY - viewport.maxY == 1)
        #expect(!viewport.contains(pixels))
        #expect(pixels.intersects(keyboard))
        #expect(pixels.intersection(keyboard).height == 1)
    }

    @Test("The native blank leading behind the navigation bar is excluded from visible recognition")
    func observedVisibleLeading() {
        let frame = CGRect(x: 367, y: 210, width: 1888, height: 392)
        let viewport = CGRect(x: 0, y: 234, width: 2622, height: 780)
        #expect(
            ShellTextReading.visibleRegion(framePixels: frame, viewportPixels: viewport)
                == CGRect(x: 0, y: 0, width: 1, height: 368.0 / 392.0))
    }

    @Test("A lower line outside the viewport is excluded rather than credited from the full capture")
    func lowerLineOutsideViewport() {
        let frame = CGRect(x: 30, y: 300, width: 300, height: 450)
        let viewport = CGRect(x: 0, y: 0, width: 900, height: 540)
        #expect(
            ShellTextReading.visibleRegion(framePixels: frame, viewportPixels: viewport)
                == CGRect(x: 0, y: 210.0 / 450.0, width: 1, height: 240.0 / 450.0))
    }

    @Test("A target outside the unobscured viewport has no recognition region")
    func outsideViewport() {
        #expect(
            ShellTextReading.visibleRegion(
                framePixels: CGRect(x: 0, y: 0, width: 100, height: 100),
                viewportPixels: CGRect(x: 0, y: 100, width: 100, height: 100)) == nil)
    }

    @Test(
        "The same native display-grid relation applies to both capture aspect ratios",
        arguments: [
            CGRect(x: 0, y: 0, width: 1206, height: 2622),
            CGRect(x: 0, y: 0, width: 2622, height: 1206),
        ])
    func fullVisibleCapture(frame: CGRect) {
        #expect(
            ShellTextReading.visibleRegion(framePixels: frame, viewportPixels: frame)
                == CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    @Test("Observed title raster570x126 maps the projected571x127 ROI to original pixels")
    func observedTitleRaster() {
        let region = ShellTextReading.visibleRegion(
            framePixels: CGRect(x: 96, y: 529, width: 571, height: 127),
            viewportPixels: CGRect(x: 199, y: 529, width: 468, height: 127))
        #expect(region == CGRect(x: 103.0 / 571.0, y: 0, width: 468.0 / 571.0, height: 1))
        #expect(
            region.flatMap { ShellTextReading.nativePixelCrop(region: $0, width: 570, height: 126, orientation: .up) }
                == CGRect(x: 103, y: 0, width: 467, height: 126))
    }

    @Test(
        "Display ROI maps to the raw top-left pixels in each cardinal pose",
        arguments: [CGImagePropertyOrientation.up, .down, .left, .right])
    func cardinalPixelCrop(orientation: CGImagePropertyOrientation) {
        let expected: [CGImagePropertyOrientation: CGRect] = [
            .up: CGRect(x: 2, y: 2, width: 4, height: 4),
            .down: CGRect(x: 6, y: 2, width: 4, height: 4),
            .left: CGRect(x: 3, y: 1, width: 6, height: 3),
            .right: CGRect(x: 3, y: 4, width: 6, height: 3),
        ]
        #expect(
            ShellTextReading.nativePixelCrop(
                region: CGRect(x: 0.125, y: 0.25, width: 0.375, height: 0.5),
                width: 12, height: 8, orientation: orientation) == expected[orientation])
    }

    @Test(
        "A whole capture retains all raw pixels in each cardinal pose",
        arguments: [CGImagePropertyOrientation.up, .down, .left, .right])
    func fullNativePixelCapture(orientation: CGImagePropertyOrientation) {
        #expect(
            ShellTextReading.nativePixelCrop(
                region: CGRect(x: 0, y: 0, width: 1, height: 1), width: 570, height: 126,
                orientation: orientation) == CGRect(x: 0, y: 0, width: 570, height: 126))
    }

    @Test("One excluded raw pixel stays excluded without expansion")
    func excludedNativePixel() {
        #expect(
            ShellTextReading.nativePixelCrop(
                region: CGRect(x: 1.0 / 570.0, y: 0, width: 569.0 / 570.0, height: 1),
                width: 570, height: 126, orientation: .up) == CGRect(x: 1, y: 0, width: 569, height: 126))
    }

    @Test(
        "Invalid, overflowing and subpixel regions cannot receive native crop credit",
        arguments: [
            CGRect.zero, CGRect(x: CGFloat.nan, y: 0, width: 1, height: 1),
            CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 1),
            CGRect(x: -1.0 / 570.0, y: 0, width: 1, height: 1),
            CGRect(x: 0, y: 0, width: 1 + 1.0 / 570.0, height: 1),
            CGRect(x: 0, y: -1.0 / 126.0, width: 1, height: 1),
            CGRect(x: 0, y: 0, width: 1, height: 1 + 1.0 / 126.0),
            CGRect(x: 0.1, y: 0, width: 0.0001, height: 1),
        ])
    func invalidNativeCrop(region: CGRect) {
        #expect(ShellTextReading.nativePixelCrop(region: region, width: 570, height: 126, orientation: .up) == nil)
    }

    @Test("Empty or negative raw rasters fail closed", arguments: [(0, 126), (570, 0), (-1, 126), (570, -1)])
    func invalidNativeRaster(size: (Int, Int)) {
        #expect(
            ShellTextReading.nativePixelCrop(
                region: CGRect(x: 0, y: 0, width: 1, height: 1), width: size.0, height: size.1,
                orientation: .up) == nil)
    }

    @Test(
        "Mirrored captures have no unverified orientation fallback",
        arguments: [CGImagePropertyOrientation.upMirrored, .downMirrored, .leftMirrored, .rightMirrored])
    func unsupportedNativeOrientation(orientation: CGImagePropertyOrientation) {
        #expect(
            ShellTextReading.nativePixelCrop(
                region: CGRect(x: 0, y: 0, width: 1, height: 1), width: 570, height: 126,
                orientation: orientation) == nil)
    }

    @Test("An extra icon-like bullet is never repaired into the expected title")
    func observedExtraBulletRemainsFailure() {
        #expect(ShellTextReading.reading(readingLines(["•Вручную"])) == "•вручную")
        #expect(ShellTextReading.reading(readingLines(["•Вручную"])) != "вручную")
    }

    @Test("The actual native Vision edge estimate still proves separate rows")
    func observedNativeBoundsOverhang() {
        let lines = [
            ShellTextReading.Line(
                text: "Планирова-",
                bounds: CGRect(
                    x: -0.0010733334660978048, y: 0.6747030346044123,
                    width: 0.9996326494019061, height: 0.23508237246360397)),
            ShellTextReading.Line(
                text: "ние пока",
                bounds: CGRect(
                    x: 0.14008619369218486, y: 0.38225255925860246,
                    width: 0.7198276124059907, height: 0.17448502758664075)),
            ShellTextReading.Line(
                text: "недоступно",
                bounds: CGRect(
                    x: 0.01077587615263341, y: 0.014184397418289585,
                    width: 0.9806034198935102, height: 0.20921985769434592)),
        ]
        #expect(ShellTextReading.reading(lines) == "планирование пока недоступно")
    }

    @Test(
        "Nonfinite and empty native estimates cannot prove continuation",
        arguments: [
            CGRect(x: .nan, y: 0.8, width: 0.8, height: 0.1),
            CGRect(x: 0.1, y: .infinity, width: 0.8, height: 0.1),
            CGRect(x: 0.1, y: 0.8, width: .infinity, height: 0.1),
            CGRect(x: 0.1, y: 0.8, width: 0.8, height: .nan),
            CGRect(x: 0.1, y: 0.8, width: 0, height: 0.1),
        ])
    func invalidNativeEstimate(bounds: CGRect) {
        let lines = [
            ShellTextReading.Line(text: "планирова-", bounds: bounds),
            readingLines(["", "ние пока недоступно"])[1],
        ]
        #expect(ShellTextReading.reading(lines) != "планирование пока недоступно")
    }

    @Test("Complete wrapped native action lines retain their entire phrase")
    func wrappedActionReading() {
        let lines = readingLines(["Save", "holding"])
        #expect(ShellTextReading.reading(lines) == "save holding")
        #expect(ShellTextReading.reading(Array(lines.reversed())) == "save holding")
        #expect(ShellTextReading.reading(readingLines(["Done"])) == "done")
        #expect(ShellTextReading.reading(readingLines(["Review opening", "changes"])) == "review opening changes")
    }

    @Test(
        "Partial, missing, duplicate and extra native action ink cannot match the complete phrase",
        arguments: [
            ["Sav", "holding"], ["Save", "hold"], ["Save"], ["holding"],
            ["Save", "Save", "holding"], ["Save", "holding", "holding"],
            ["Save", "holding", "Cancel"], ["•Save", "holding"], ["holding", "Save"],
        ])
    func incompleteActionReading(text: [String]) {
        #expect(ShellTextReading.reading(readingLines(text)) != "save holding")
    }

    @Test("The observed Cyrillic case-only OCR error retains all letters")
    func observedCaseOnlyError() {
        #expect(
            ShellTextReading.reading(readingLines(["Добавление операций поКа недоступно"]))
                == "добавление операций пока недоступно"
        )
    }

    @Test("The observed native line-end hyphen retains the complete Russian word")
    func observedNativeContinuation() {
        #expect(
            ShellTextReading.reading(readingLines(["Планирова-", "ние пока недоступно"]))
                == "планирование пока недоступно"
        )
    }

    @Test(
        "Missing text and noncase changes are not repaired",
        arguments: [
            "планирование пока недосту...", "планирование пока недоступно…", "планирова пока недоступно",
            "планирование недоступно", "планирова-ние пока недоступно", "планирова--ние пока недоступно",
            "плaнирование пока недоступно", "планированиé пока недоступно",
        ])
    func incompleteReading(text: String) {
        #expect(ShellTextReading.reading(readingLines([text])) != "планирование пока недоступно")
    }

    @Test("A missing continuation syllable stays missing")
    func missingContinuation() {
        #expect(
            ShellTextReading.reading(readingLines(["планирова-", "ие пока недоступно"]))
                != "планирование пока недоступно"
        )
    }

    @Test("An omitted description word is not reconstructed")
    func missingDescriptionWord() {
        #expect(
            ShellTextReading.reading(readingLines(["nothing is stored here yet."]))
                != "nothing is stored or shown here yet."
        )
    }

    @Test("A same-row hyphen is not a native line break")
    func sameRowFragments() {
        let bounds = CGRect(x: 0.1, y: 0.8, width: 0.3, height: 0.1)
        let lines = [
            ShellTextReading.Line(text: "планирова-", bounds: bounds),
            ShellTextReading.Line(text: "ние пока недоступно", bounds: bounds.offsetBy(dx: 0.4, dy: 0)),
        ]
        #expect(ShellTextReading.reading(lines) != "планирование пока недоступно")
    }

    @Test("A double hyphen at a row boundary is preserved")
    func doubleHyphen() {
        #expect(
            ShellTextReading.reading(readingLines(["планирова--", "ние пока недоступно"]))
                == "планирова-- ние пока недоступно"
        )
    }

    @Test("A raw capitalized next word is not a continuation")
    func capitalizedNextWord() {
        #expect(
            ShellTextReading.reading(readingLines(["планирова-", "Ние пока недоступно"]))
                != "планирование пока недоступно"
        )
    }

    @Test("A lexical word-internal hyphen is preserved")
    func lexicalHyphen() {
        #expect(ShellTextReading.reading(readingLines(["state-of-the-art"])) == "state-of-the-art")
    }

    @Test("An ambiguous wrapped lexical hyphen cannot silently match its canonical word")
    func ambiguousLexicalHyphen() {
        #expect(ShellTextReading.reading(readingLines(["well-", "being"])) != "well-being")
    }

    @Test("The Latin confusable is not changed into Cyrillic")
    func scriptConfusable() {
        #expect(ShellTextReading.reading(readingLines(["поKа"])) != "пока")
    }

    @Test("Zero-height geometry cannot prove continuation")
    func emptyGeometry() {
        let lines = [
            ShellTextReading.Line(text: "планирова-", bounds: .zero),
            ShellTextReading.Line(text: "ние пока недоступно", bounds: .zero),
        ]
        #expect(ShellTextReading.reading(lines) != "планирование пока недоступно")
    }

    @Test("Vertically overlapping observations cannot prove different rows")
    func overlappingRows() {
        let lines = [
            ShellTextReading.Line(text: "планирова-", bounds: CGRect(x: 0.1, y: 0.8, width: 0.8, height: 0.1)),
            ShellTextReading.Line(
                text: "ние пока недоступно", bounds: CGRect(x: 0.1, y: 0.75, width: 0.8, height: 0.1)),
        ]
        #expect(ShellTextReading.reading(lines) == "планирова- ние пока недоступно")
    }

    @Test("An overlapping right-hand peer makes the preceding line end ambiguous")
    func rightHandPeer() {
        var lines = readingLines(["планирова-", "ние пока недоступно"])
        lines.append(.init(text: "ещё", bounds: CGRect(x: 0.9, y: 0.35, width: 0.1, height: 0.5)))
        #expect(ShellTextReading.reading(lines).contains("планирова-"))
    }

    @Test("An overlapping left-hand peer makes the following line start ambiguous")
    func leftHandPeer() {
        var lines = readingLines(["планирова-", "ние пока недоступно"])
        lines.append(.init(text: "ещё", bounds: CGRect(x: 0, y: 0.3, width: 0.05, height: 0.4)))
        #expect(ShellTextReading.reading(lines).contains("планирова-"))
    }
}
