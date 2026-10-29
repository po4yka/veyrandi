#if os(iOS)
    import SwiftUI

    /// Hidden input exposes only the replacement typed into the currently focused field.
    struct NativeOverviewPrivateField: View {
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        let focus: FocusState<String?>.Binding
        var decimal = false
        @Environment(\.amountsHidden) private var hidden
        @State private var projection = NativeRetainedNameInput()
        private var focused: Bool { focus.wrappedValue == identifier }
        var body: some View {
            NativeInvestmentFieldLayout {
                Text.shell(title).fixedSize(horizontal: false, vertical: true)
                TextField(
                    text: Binding(
                        get: { projection.text(text, hidden: hidden, focused: focused) },
                        set: { replacement in
                            if let accepted = projection.replace(replacement, hidden: hidden, focused: focused) {
                                text = accepted
                            }
                        })
                ) { Text.shell(title) }
                .keyboardType(decimal ? .decimalPad : .default)
                .focused(focus, equals: identifier)
                .submitLabel(.done)
                .onSubmit { focus.wrappedValue = nil }
                .onChange(of: focused) { _, _ in projection.reset() }
                .onChange(of: hidden) { _, _ in
                    if focused { focus.wrappedValue = nil }
                    projection.reset()
                }
                .accessibilityIdentifier(identifier)
                .accessibilityLabel(Text.shell(title))
            }
        }
    }
#endif
