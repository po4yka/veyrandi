#if os(iOS)
    import SwiftUI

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

    struct NativeTransactionSelectionValue: ViewModifier {
        let selecting: Bool
        let selected: Bool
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
