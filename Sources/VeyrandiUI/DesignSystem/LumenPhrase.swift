#if os(iOS)
    import Foundation
    import SwiftUI

    /// A localized phrase with one value that leads it, such as "9 days to start" or "50% of your net pay". The
    /// translation keeps its word order; the first place where the shown value stands takes the `lead`
    /// attributes and the words take the `base` attributes. A translation that does not show the value as given
    /// shows in the `base` attributes only, so the phrase never loses text.
    enum LumenPhrase {
        @MainActor static func styled(
            _ phrase: String.LocalizationValue, value: String, locale: Locale, base: AttributeContainer,
            lead: AttributeContainer
        ) -> AttributedString {
            var text = AttributedString(
                localized: phrase, bundle: VeyrandiTypography.localizationBundle, locale: locale)
            text.mergeAttributes(base)
            if let range = text.range(of: value) { text[range].mergeAttributes(lead) }
            return text
        }

        /// The attributes of a font and an ink.
        static func attributes(_ font: Font, _ ink: Color) -> AttributeContainer {
            var container = AttributeContainer()
            container.font = font
            container.foregroundColor = ink
            return container
        }
    }
#endif
