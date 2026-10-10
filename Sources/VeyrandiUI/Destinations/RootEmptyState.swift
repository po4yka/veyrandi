#if os(iOS)
    import SwiftUI

    /// The state of a root whose feature does not exist yet. It names the section and shows no figure.
    struct RootEmptyState: View {
        let destination: RootDestination

        var body: some View {
            ContentUnavailableView {
                Label {
                    Text.shell(LocalizedStringKey(destination.emptyTitleKey))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("shell.empty." + destination.rawValue)
                } icon: {
                    Image(systemName: destination.symbolName)
                }
            } description: {
                Text.shell("Nothing is stored or shown here yet.")
            }
        }
    }
#endif
