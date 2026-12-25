public import Foundation
import VeyrandiPresentation

public enum NativePlanningOwnerLabel {
    public enum Kind: Sendable { case budget, goal }

    public static func text(_ original: String, kind: Kind, hidden: Bool, locale: Locale) -> String {
        NativeNameMask.name(original, hidden: hidden)
    }
}
