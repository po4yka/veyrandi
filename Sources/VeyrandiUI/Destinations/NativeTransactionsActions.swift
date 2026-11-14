#if os(iOS)
    import SwiftUI

    /// Filters in the list of Transactions while Search is on. The other commands are in the More menu.
    struct NativeTransactionsFiltersButton: View {
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                Label {
                    Text.shell("Filters")
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.filters")
        }
    }

    /// The accessibility value of a record row in Select mode, or its selected trait beside the detail pane.
    struct NativeTransactionSelectionValue: ViewModifier {
        let selecting: Bool
        let selected: Bool
        /// The record that the detail pane shows. The row is a button, so it states the list selection itself.
        let open: Bool
        @ViewBuilder func body(content: Content) -> some View {
            if selecting {
                content.accessibilityValue(Text.shell(selected ? "Selected" : "Not selected"))
            } else if open {
                content.accessibilityAddTraits(.isSelected)
            } else {
                content
            }
        }
    }
#endif
