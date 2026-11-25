public import Foundation
public import VeyrandiCore

public enum NativeInvestmentPriceOriginLabel {
    public static func text(_ origin: PriceOrigin, hidden: Bool, locale: Locale) -> String {
        switch origin {
        case .manual: Localizer(locale: locale)("Manual price")
        case .provider(let identifier, _): hidden ? Localizer(locale: locale)("Provider price") : identifier
        }
    }
}
