#if os(iOS)
    import SwiftUI

    extension LayoutDirection {
        func flow(_ parts: [String]) -> String {
            guard self == .rightToLeft else { return parts.joined(separator: " → ") }
            return "\u{200F}" + parts.joined(separator: " \u{200F}←\u{200F} ")
        }
    }
#endif
