#if os(iOS)
    import SwiftUI

    /// Hidden input exposes only the replacement typed into the currently focused field.
    struct NativeOverviewPrivateField: View {
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        var decimal = false
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool
        @State private var projection = NativeRetainedNameInput()
        var body: some View {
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
            .focused($focused)
            .submitLabel(.done)
            .onSubmit { focused = false }
            .toolbar {
                if focused {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button {
                            focused = false
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier(identifier + ".done")
                    }
                }
            }
            .onChange(of: focused) { _, _ in projection.reset() }
            .onChange(of: hidden) { _, _ in
                focused = false; projection.reset()
            }
            .accessibilityIdentifier(identifier)
        }
    }
#endif
