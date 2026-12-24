#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeOverviewPrivateField: View {
        enum Style { case stacked, bare, row }
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        let focus: FocusState<String?>.Binding
        var decimal = false
        var style = Style.stacked
        @Environment(\.amountsHidden) private var hidden
        @State private var projection = NativeRetainedNameInput()
        private var focused: Bool { focus.wrappedValue == identifier }
        var body: some View {
            switch style {
            case .stacked:
                NativeInvestmentFieldLayout {
                    Text.shell(title).fixedSize(horizontal: false, vertical: true)
                    input
                }
            case .bare: input
            case .row:
                LabeledContent {
                    input.multilineTextAlignment(.trailing).foregroundStyle(Color.primary)
                } label: {
                    Text.shell(title)
                }
            }
        }
        private var input: some View {
            TextField(
                text: Binding(
                    get: { projection.text(text, hidden: hidden, focused: focused) },
                    set: { replacement in
                        if let accepted = projection.replace(replacement, hidden: hidden, focused: focused) {
                            text = accepted
                        }
                    })
            ) {
                (style == .row && !hidden
                    ? Text(verbatim: "0") : Text.shell(style == .row ? "Amounts are hidden" : title))
                    .foregroundStyle(Lumen.secondaryInk)
            }
            .fieldKeyboard(decimal ? .decimalPad : .default)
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
#endif
