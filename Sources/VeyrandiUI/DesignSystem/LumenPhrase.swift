#if os(iOS)
    import Foundation
    import SwiftUI

    enum LumenPhrase {
        @MainActor static func styled(
            _ phrase: String.LocalizationValue, value: String, locale: Locale, base: AttributeContainer,
            lead: AttributeContainer
        ) -> AttributedString {
            var text = AttributedString(
                localized: LocalizedStringResource(phrase, locale: locale, bundle: .atURL(Bundle.veyrandiUI.bundleURL)))
            text.mergeAttributes(base)
            if let range = text.range(of: value) { text[range].mergeAttributes(lead) }
            return text
        }

        static func attributes(_ font: Font, _ ink: Color) -> AttributeContainer {
            var container = AttributeContainer()
            container.font = font
            container.foregroundColor = ink
            return container
        }
    }
#endif
