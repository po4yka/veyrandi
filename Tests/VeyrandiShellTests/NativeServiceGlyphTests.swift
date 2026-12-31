import CoreGraphics
import SwiftUI
import Testing
import VeyrandiApplication

@testable import VeyrandiPresentation

@MainActor
struct NativeServiceGlyphTests {
    @Test(arguments: ["U", "Q", "Ё", "楽"])
    func aLetterIsInTheCenterOfItsFrame(_ letter: String) {
        let ink = NativeServiceGlyph.outline(ofLetter: letter).boundingRect
        #expect(ink.width > 1 && ink.height > 1)
        #expect(abs(ink.midX - 12) < 0.1 && abs(ink.midY - 12) < 0.1)
    }

    @Test func eachServiceHasADrawnMarkOrALetter() {
        let drawn = NativeServiceCatalog.all.filter { $0.mark != nil }
        #expect(!drawn.isEmpty)
        #expect(ServiceMarks.outline(NativeServiceGlyph.letterFrame) != nil)
        for brand in drawn {
            #expect(brand.mark.flatMap(ServiceMarks.outline) != nil, "\(brand.id)")
        }
        for brand in NativeServiceCatalog.all where brand.mark == nil {
            #expect(NativeServiceGlyph.letter(brand.name) != "?", "\(brand.id)")
        }
    }

    @Test func eachDrawnMarkHasInkInsideItsBox() throws {
        let marks = Set(NativeServiceCatalog.all.compactMap(\.mark)).union([NativeServiceGlyph.letterFrame])
        for mark in marks {
            let outline = try #require(ServiceMarks.outline(mark), "\(mark)")
            let ink = outline.body.boundingRect
            #expect(ink.width > 1 && ink.height > 1, "\(mark)")
            #expect(ink.minX >= -0.5 && ink.maxX <= NativeServiceGlyph.box + 0.5, "\(mark)")
            #expect(ink.minY >= -0.5 && ink.maxY <= NativeServiceGlyph.box + 0.5, "\(mark)")
        }
    }

    @Test func anUnknownMarkHasNoOutline() {
        #expect(ServiceMarks.outline("no-such-service") == nil)
    }

    @Test func anOutlineAddsEachStepToThePointBefore() throws {
        let square = try #require(ServiceOutline.path("100 100 1000 0 0 1000 -1000 0"))
        #expect(square.boundingRect == CGRect(x: 1, y: 1, width: 10, height: 10))
        let two = try #require(ServiceOutline.path("0 0 100 0 0 100;500 500 100 0 0 100"))
        #expect(two.boundingRect == CGRect(x: 0, y: 0, width: 6, height: 6))
    }

    @Test(arguments: ["0 0 100 0", "0 0 100 0 0", "0 0 100 0 0 100;0 0 100"])
    func aMalformedOutlineHasNoPath(_ text: String) {
        #expect(ServiceOutline.path(text) == nil)
    }

    @Test(arguments: [("Netflix", "N"), ("  1Password", "1"), ("éclair", "É"), ("+ ++", "?"), ("", "?")])
    func theLetterIsTheFirstLetterOrDigitOfTheName(_ name: String, _ letter: String) {
        #expect(NativeServiceGlyph.letter(name) == letter)
    }

    @Test func aDrawnMarkAndALetterBothLeaveInk() throws {
        let drawn = try #require(NativeServiceCatalog.all.first { $0.mark != nil })
        let lettered = try #require(NativeServiceCatalog.all.first { $0.mark == nil })
        for brand in [drawn, lettered] {
            #expect(inkedPixels(NativeServiceGlyph(service: brand, size: 48, isGlass: true)) > 50, "\(brand.id)")
            #expect(inkedPixels(NativeServiceGlyph(service: brand, size: 48, isGlass: false)) > 50, "\(brand.id)")
            #expect(inkedPixels(NativeServiceGlyph.image(brand, side: 48, height: 60)) > 50, "\(brand.id)")
        }
    }

    private func inkedPixels(_ view: some View) -> Int {
        let renderer = ImageRenderer(content: view.foregroundStyle(Color.black))
        renderer.scale = 1
        guard let image = renderer.cgImage else { return 0 }
        let (width, height) = (image.width, image.height)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return 0 }
        return stride(from: 3, to: pixels.count, by: 4).count { pixels[$0] > 0 }
    }
}
