#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePurchaseInputField: View {
        let label: LocalizedStringKey
        @Binding var value: String
        let identifier: String
        var numeric = true
        var showsLabel = false
        var savedRevision: Revision?
        var editing: FocusState<String?>.Binding?
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool
        @State private var display = NativeRetainedNameInput()

        var body: some View {
            if hidden && !showsLabel {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(label).font(Font.allo(.subheadline)).accessibilityHidden(true)
                    field
                }
            } else {
                field
            }
        }

        private var field: some View {
            TextField(text: input, prompt: prompt) {
                Text.shell(label)
            }
            .fieldKeyboard(numeric ? .decimalPad : .default)
            .focused($focused)
            .accessibilityIdentifier(identifier)
            .onChange(of: focused) { display.reset() }
            .onChange(of: hidden) { endEditing() }
            .onChange(of: savedRevision) { if hidden { endEditing() } }
            .modifier(NativePurchaseFormFocus(editing: editing, identifier: identifier))
        }

        private func endEditing() {
            focused = false
            display.reset()
        }

        private var prompt: Text {
            let empty: LocalizedStringKey = showsLabel || hidden ? "Not set" : label
            return Text.shell(hidden && !value.isEmpty ? "Hidden value; enter a replacement" : empty)
                .foregroundStyle(Lumen.secondaryInk)
        }

        private var input: Binding<String> {
            Binding(
                get: { display.text(value, hidden: hidden, focused: focused) },
                set: { next in
                    if let replacement = display.replace(next, hidden: hidden, focused: focused) {
                        value = replacement
                    }
                })
        }
    }

    private struct NativePurchaseFormFocus: ViewModifier {
        let editing: FocusState<String?>.Binding?
        let identifier: String

        func body(content: Content) -> some View {
            if let editing {
                content.focused(editing, equals: identifier)
            } else {
                content
            }
        }
    }

    struct NativePurchaseCancel: View {
        let edited: Bool
        let saving: Bool
        @Environment(\.dismiss) private var dismiss
        @State private var confirmDiscard = false

        var body: some View {
            Button {
                if edited { confirmDiscard = true } else { dismiss() }
            } label: {
                Text.shell("Cancel")
            }
            .disabled(saving)
            .alert(Text.shell("Discard these changes?"), isPresented: $confirmDiscard) {
                Button(role: .destructive) {
                    if !saving { dismiss() }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }
    }
#endif
