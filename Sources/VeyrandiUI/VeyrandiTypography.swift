import CoreText
import SwiftUI

/// Product fonts that scale with native text styles.
///
/// Content styles use the system font. Display styles use the bundled Geist faces for
/// hero figures and summary sentences (DESIGN.md §2).
@MainActor
public enum VeyrandiTypography {
    public enum Style: Sendable {
        case title, headline, body, callout, caption
        case hero, summary, summaryChip

        fileprivate var display: (name: String, size: CGFloat)? {
            switch self {
            case .hero: ("Geist-Bold", 34)
            case .summary: ("Geist-SemiBold", 22)
            case .summaryChip: ("Geist-Medium", 17)
            case .title, .headline, .body, .callout, .caption: nil
            }
        }

        fileprivate var textStyle: Font.TextStyle {
            switch self {
            case .hero: .largeTitle
            case .title, .summary: .title2
            case .headline: .headline
            case .body, .summaryChip: .body
            case .callout: .callout
            case .caption: .caption
            }
        }

        fileprivate var systemWeight: Font.Weight {
            switch self {
            case .title, .hero: .bold
            case .headline, .summary: .semibold
            case .callout, .summaryChip: .medium
            case .body, .caption: .regular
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

    /// The selected face (nil for the system font), native text style, and weight of a style.
    public struct Specification: Equatable, Sendable {
        public let face: String?
        public let textStyle: Font.TextStyle
        public let weight: Font.Weight

        public init(face: String?, textStyle: Font.TextStyle, weight: Font.Weight) {
            self.face = face
            self.textStyle = textStyle
            self.weight = weight
        }
    }

    public nonisolated static func specification(of style: Style) -> Specification {
        Specification(face: style.display?.name, textStyle: style.textStyle, weight: style.systemWeight)
    }

    public static func font(_ style: Style) -> Font {
        let system = Font.system(style.textStyle, weight: style.systemWeight)
        guard let display = style.display, registered else {
            return system
        }
        return .custom(display.name, size: display.size, relativeTo: style.textStyle)
    }
}
