import CoreText
import Foundation
public import SwiftUI
import Synchronization
public import VeyrandiApplication

struct ServiceOutline: Sendable {
    let body: Path
    let light: Path

    static func path(_ text: String) -> Path? {
        var path = Path()
        for loop in text.split(separator: ";") {
            let steps = loop.split(separator: " ").compactMap { Int($0) }
            guard steps.count >= 6, steps.count.isMultiple(of: 2) else { return nil }
            var (column, row) = (0, 0)
            var points: [CGPoint] = []
            for index in stride(from: 0, to: steps.count, by: 2) {
                column += steps[index]
                row += steps[index + 1]
                points.append(CGPoint(x: Double(column) / 100, y: Double(row) / 100))
            }
            path.addLines(points)
            path.closeSubpath()
        }
        return path
    }
}

enum ServiceMarks {
    private struct Drawn: Decodable {
        let body: String
        let light: String
    }

    private static let drawn: [String: Drawn] = {
        do {
            guard let url = Bundle.presentation.url(forResource: "ServiceMarks", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([String: Drawn].self, from: Data(contentsOf: url))
        } catch {
            NativeFailureLog.record("service marks load", error)
            return [:]
        }
    }()
    private static let outlines = Mutex<[String: ServiceOutline]>([:])

    static func outline(_ name: String) -> ServiceOutline? {
        outlines.withLock { known in
            if let outline = known[name] { return outline }
            guard let text = drawn[name], let body = ServiceOutline.path(text.body),
                let light = ServiceOutline.path(text.light)
            else { return nil }
            let outline = ServiceOutline(body: body, light: light)
            known[name] = outline
            return outline
        }
    }
}

public struct NativeServiceGlyph: View {
    static let box: CGFloat = 24
    static let glassLight = 0.5
    static let letterFrame = "letter-frame"

    let service: NativeServiceBrand
    let size: CGFloat
    let isGlass: Bool

    public init(service: NativeServiceBrand, size: CGFloat, isGlass: Bool) {
        self.service = service
        self.size = size
        self.isGlass = isGlass
    }

    public var body: some View {
        Canvas { context, area in
            Self.draw(service, side: area.width, light: isGlass ? Self.glassLight : 1, in: context)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    public static func image(_ service: NativeServiceBrand, side: CGFloat, height: CGFloat) -> Image {
        Image(size: CGSize(width: side, height: height), label: nil, opaque: false, colorMode: .nonLinear) { context in
            var inner = context
            inner.translateBy(x: 0, y: (height - side) / 2)
            draw(service, side: side, light: 1, in: inner)
        }
        .renderingMode(.template)
    }

    static func letter(_ name: String) -> String {
        String(name.first { $0.isLetter || $0.isNumber } ?? "?").uppercased()
    }

    static func outline(ofLetter letter: String) -> Path {
        let units = Array(letter.utf16)
        let font = CTFontCreateForString(
            CTFontCreateWithName("Allo-Bold" as CFString, 12, nil), letter as CFString,
            CFRange(location: 0, length: units.count))
        var glyphs = [CGGlyph](repeating: 0, count: units.count)
        guard CTFontGetGlyphsForCharacters(font, units, &glyphs, units.count), let glyph = glyphs.first,
            let outline = CTFontCreatePathForGlyph(font, glyph, nil)
        else { return Path() }
        let ink = outline.boundingBoxOfPath
        return Path(outline).applying(
            CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: box / 2 - ink.midX, ty: box / 2 + ink.midY))
    }

    private static func draw(
        _ service: NativeServiceBrand, side: CGFloat, light: Double, in context: GraphicsContext
    ) {
        var inner = context
        inner.scaleBy(x: side / box, y: side / box)
        let mark = service.mark.flatMap(ServiceMarks.outline)
        if mark == nil { inner.fill(outline(ofLetter: letter(service.name)), with: .foreground) }
        guard let outline = mark ?? ServiceMarks.outline(letterFrame) else { return }
        inner.fill(outline.body, with: .foreground)
        inner.opacity = light
        inner.fill(outline.light, with: .foreground)
    }
}
