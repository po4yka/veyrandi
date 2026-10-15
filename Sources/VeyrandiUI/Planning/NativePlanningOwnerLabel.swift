public import Foundation

/// A planning owner label is projected before visible and spoken output.
public enum NativePlanningOwnerLabel {
    public enum Kind: Sendable { case budget, goal }

    public static func text(_ original: String, kind: Kind, hidden: Bool, locale: Locale) -> String {
        guard hidden else { return original }
        let localizer = Localizer(locale: locale)
        return switch kind {
        case .budget: localizer("Budget")
        case .goal: localizer("Goal")
        }
    }
}
