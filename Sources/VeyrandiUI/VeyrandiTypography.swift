import CoreText
import SwiftUI

/// Product fonts that scale with native text styles.
///
/// Content styles use the system font. Display styles use the bundled Geist faces for
/// hero figures and summary sentences (DESIGN.md §2): a hero is 48 pt on a lead sheet and
/// 34 pt on a card, with its currency at about 0.58 of the digits; a sentence is Title 2 on a
/// lead sheet and Title 3 on a card, with its chip at about 0.86 of the sentence.
@MainActor
public enum VeyrandiTypography {
    public enum Style: Sendable {
        case title, headline, body, callout, caption
        case hero, summary, summaryChip
        case cardCaption, stateWordLead, stateWord
        case heroLead, heroLeadSymbol, heroSymbol, summaryCard, summaryCardChip

        fileprivate var display: (name: String, size: CGFloat)? {
            switch self {
            case .heroLead: ("Geist-Bold", 48)
            case .hero: ("Geist-Bold", 34)
            case .heroLeadSymbol: ("Geist-Medium", 28)
            case .heroSymbol: ("Geist-Medium", 20)
            case .summary: ("Geist-SemiBold", 22)
            case .summaryCard: ("Geist-SemiBold", 20)
            case .summaryChip: ("Geist-Medium", 19)
            case .summaryCardChip: ("Geist-Medium", 17)
            case .title, .headline, .body, .callout, .caption, .cardCaption, .stateWordLead, .stateWord: nil
            }
        }

        fileprivate var textStyle: Font.TextStyle {
            switch self {
            case .heroLead, .hero, .heroLeadSymbol, .heroSymbol: .largeTitle
            case .stateWordLead: .title
            case .title, .summary, .summaryChip, .stateWord: .title2
            case .summaryCard, .summaryCardChip: .title3
            case .headline: .headline
            case .body: .body
            case .callout: .callout
            case .cardCaption: .subheadline
            case .caption: .caption
            }
        }

        fileprivate var systemWeight: Font.Weight {
            switch self {
            case .title, .heroLead, .hero: .bold
            case .headline, .summary, .summaryCard, .stateWordLead, .stateWord: .semibold
            case .callout, .summaryChip, .summaryCardChip, .heroLeadSymbol, .heroSymbol: .medium
            case .body, .caption, .cardCaption: .regular
            }
        }
    }

    private static let registered: Bool = {
        let names = ["Geist-Regular", "Geist-Medium", "Geist-SemiBold", "Geist-Bold"]
        return names.allSatisfy { name in
            guard let url = Bundle.module.url(forResource: name, withExtension: "ttf") else {
                return false
            }
            return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()

    /// The selected face and size (nil for the system font), native text style, and weight of a style.
    public struct Specification: Equatable, Sendable {
        public let face: String?
        public let size: CGFloat?
        public let textStyle: Font.TextStyle
        public let weight: Font.Weight

        public init(face: String?, size: CGFloat? = nil, textStyle: Font.TextStyle, weight: Font.Weight) {
            self.face = face
            self.size = size
            self.textStyle = textStyle
            self.weight = weight
        }
    }

    public nonisolated static func specification(of style: Style) -> Specification {
        Specification(
            face: style.display?.name, size: style.display?.size, textStyle: style.textStyle, weight: style.systemWeight
        )
    }

    public static func font(_ style: Style) -> Font {
        let system = Font.system(style.textStyle, weight: style.systemWeight)
        guard let display = style.display, registered else {
            return system
        }
        return .custom(display.name, size: display.size, relativeTo: style.textStyle)
    }
}
