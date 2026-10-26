#if os(iOS)
    import SwiftUI

    /// Hidden input exposes only the replacement typed into the currently focused field.
    struct NativeOverviewPrivateField: View {
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        var decimal = false
        var focus: FocusState<String?>.Binding
        @Environment(\.amountsHidden) private var hidden
        @State private var projection = NativeRetainedNameInput()
        private var focused: Bool { focus.wrappedValue == identifier }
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
            .focused(focus, equals: identifier)
            .submitLabel(.done)
            .onSubmit { focus.wrappedValue = nil }
            .onChange(of: focused) { _, _ in projection.reset() }
            .onChange(of: hidden) { _, _ in
                focus.wrappedValue = nil; projection.reset()
            }
            .accessibilityIdentifier(identifier)
        }
    }

    struct NativeOverviewInputDone: View {
        var focus: FocusState<String?>.Binding
        var body: some View {
            if let identifier = focus.wrappedValue {
                Button {
                    focus.wrappedValue = nil
                } label: {
                    Text.shell("Done").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier(identifier + ".done")
                .padding(.horizontal)
                .background(.background)
            }
        }
    }
#endif
