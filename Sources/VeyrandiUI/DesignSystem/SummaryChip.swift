public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore
import VeyrandiPresentation

public struct SummaryChip: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case category(EntityID<VeyrandiCore.Category>, color: Color)
        case uncategorized
        case account
        case trip
        case subscription(color: Color?, service: NativeServiceBrand? = nil)
    }

    public enum Tone: Hashable, Sendable {
        case category(Color)
        case label
    }

    public struct Style: Hashable, Sendable {
        public let glyph: String
        public let service: NativeServiceBrand?
        public let tone: Tone

        public init(glyph: String, service: NativeServiceBrand? = nil, tone: Tone) {
            self.glyph = glyph
            self.service = service
            self.tone = tone
        }
    }

    public let kind: Kind
    public let name: String
    public let glyph: String?

    public init(kind: Kind, name: String, glyph: String? = nil) {
        self.kind = kind
        self.name = name
        self.glyph = glyph
    }

    public static let bundledGlyphs = Set(CategoryIcon.allCases.map(\.rawValue))
        .union(["circle-question-mark", "wallet"])

    static func capsuleName(_ name: String) -> String {
        name.replacingOccurrences(of: " ", with: "\u{00A0}").replacingOccurrences(of: "-", with: "\u{2011}")
            .map(String.init).joined(separator: "\u{2060}")
    }

    public static var glyphBundle: Bundle { .presentation }

    public var style: Style {
        switch kind {
        case .category(_, let color):
            let glyph = glyph.flatMap { Self.bundledGlyphs.contains($0) ? $0 : nil } ?? "tag"
            return Style(glyph: glyph, tone: .category(color))
        case .uncategorized: return Style(glyph: "circle-question-mark", tone: .label)
        case .account: return Style(glyph: "wallet", tone: .label)
        case .trip: return Style(glyph: "luggage", tone: .label)
        case .subscription(let color, let service):
            return Style(glyph: "refresh-cw", service: service, tone: color.map(Tone.category) ?? .label)
        }
    }
}
