#if os(iOS)
    import SwiftUI

    extension Text {
        /// A string of the package catalog. The convenience initializer with a bare string resolves in the main
        /// bundle, so the shell views use this helper.
        @MainActor
        static func shell(_ key: LocalizedStringKey) -> Text {
            Text(key, bundle: VeyrandiTypography.localizationBundle)
        }
    }
#endif
