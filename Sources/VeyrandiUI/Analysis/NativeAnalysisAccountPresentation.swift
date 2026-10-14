public import Foundation

/// Account identity is projected before visible or accessibility presentation.
public enum NativeAnalysisAccountPresentation {
    public static func name(_ name: String, hidden: Bool, locale: Locale) -> String {
        hidden ? Localizer(locale: locale)("Account") : name
    }
}
