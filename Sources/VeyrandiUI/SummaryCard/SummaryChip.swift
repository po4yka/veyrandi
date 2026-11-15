public import SwiftUI
public import VeyrandiCore

/// The one entity that a summary sentence names inline (DESIGN.md §4). The chip is not a control.
public struct SummaryChip: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case category(EntityID<VeyrandiCore.Category>, color: Color)
        case uncategorized
        case account
        case trip
        /// A subscription takes the color of its stored category; without one, or with no merchant mark, the chip is
        /// neutral.
        case subscription(color: Color?)
    }

    /// A category tone colors the glyph and tints the capsule; the label tone draws the glyph in the label color
    /// on the neutral fill.
    public enum Tone: Hashable, Sendable {
        case category(Color)
        case label
    }

    public struct Style: Hashable, Sendable {
        public let glyph: String
        public let tone: Tone

        public init(glyph: String, tone: Tone) {
            self.glyph = glyph
            self.tone = tone
        }
    }

    public let kind: Kind
    public let name: String
    /// The Lucide glyph name of a category. Other kinds use the glyph of their kind.
    public let glyph: String?

    public init(kind: Kind, name: String, glyph: String? = nil) {
        self.kind = kind
        self.name = name
        self.glyph = glyph
    }

    /// The Lucide custom symbols in `Symbols.xcassets`: the category glyphs of DESIGN.md section 2, the account
    /// glyph, and the generic `tag` glyph.
    public static let bundledGlyphs: Set<String> = [
        "house", "shopping-basket", "utensils", "bus", "calendar-sync", "heart-pulse", "receipt-text", "plane",
        "circle-dashed", "wallet", "tag",
    ]

    /// The name of the capsule form as one unbreakable run. U+00A0 and U+2011 replace spaces and hyphens, and a
    /// word joiner (U+2060) between grapheme clusters closes the other break opportunities, such as after "/",
    /// after a spaced dash, or between CJK characters. Kerning is unchanged.
    static func capsuleName(_ name: String) -> String {
        name.replacingOccurrences(of: " ", with: "\u{00A0}").replacingOccurrences(of: "-", with: "\u{2011}")
            .map(String.init).joined(separator: "\u{2060}")
    }

    /// The bundle that holds the chip glyphs, for `Image(_:bundle:)`.
    public static var glyphBundle: Bundle { .module }

    public var style: Style {
        switch kind {
        case .category(_, let color):
            let glyph = glyph.flatMap { Self.bundledGlyphs.contains($0) ? $0 : nil } ?? "tag"
            return Style(glyph: glyph, tone: .category(color))
        case .uncategorized: return Style(glyph: "circle-dashed", tone: .label)
        case .account: return Style(glyph: "wallet", tone: .label)
        case .trip: return Style(glyph: "plane", tone: .label)
        case .subscription(let color?): return Style(glyph: "calendar-sync", tone: .category(color))
        case .subscription(nil): return Style(glyph: "calendar-sync", tone: .label)
        }
    }
}
