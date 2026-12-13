#if os(iOS)
    import SwiftUI

    @MainActor func rootMenuItem(
        _ title: LocalizedStringKey, symbol: String, id: String, _ action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text.shell(title)
            } icon: {
                Image(systemName: symbol)
            }
        }
        .accessibilityIdentifier(id)
    }
#endif
