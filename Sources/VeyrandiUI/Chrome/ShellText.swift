#if os(iOS)
    import SwiftUI

    extension Text {
        @MainActor
        static func shell(_ key: LocalizedStringKey) -> Text {
            Text(key, bundle: VeyrandiTypography.localizationBundle)
        }
    }
#endif
