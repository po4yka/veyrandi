import CoreText
import SwiftUI

/// Product content fonts that scale with native text styles.
@MainActor
public enum VeyrandiTypography {
    public enum Style {
        case title, headline, body, callout, caption

        fileprivate var specification: (name: String, size: CGFloat, relativeTo: Font.TextStyle) {
            switch self {
            case .title: ("Geist-Bold", 22, .title2)
            case .headline: ("Geist-SemiBold", 17, .headline)
            case .body: ("Geist-Regular", 17, .body)
            case .callout: ("Geist-Medium", 16, .callout)
            case .caption: ("Geist-Regular", 12, .caption)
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

    public static func font(_ style: Style) -> Font {
        let specification = style.specification
        guard registered else {
            return .system(specification.relativeTo)
        }
        return .custom(specification.name, size: specification.size, relativeTo: specification.relativeTo)
    }
}
