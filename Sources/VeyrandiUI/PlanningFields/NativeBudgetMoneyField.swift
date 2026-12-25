#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeBudgetMoneyField: View {
        let label: Text
        @Binding var text: String
        let identifier: String
        var focused: FocusState<String?>.Binding
        @Binding var typedFields: Set<String>
        var currencyCode: String?
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LabeledContent {
                HStack(spacing: 8) {
                    TextField(
                        text: Binding(
                            get: {
                                !hidden || (focused.wrappedValue == identifier && typedFields.contains(identifier))
                                    ? text : ""
                            },
                            set: { value in
                                guard !hidden || focused.wrappedValue == identifier else { return }
                                typedFields.insert(identifier); text = value
                            }),
                        prompt: Text(verbatim: hidden && !text.isEmpty ? "•••" : "0")
                            .foregroundStyle(Lumen.secondaryInk)
                    ) { label }
                    .accessibilityLabel(label)
                    .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                    .focused(focused, equals: identifier).accessibilityIdentifier(identifier)
                    if let currencyCode { Text(verbatim: currencyCode) }
                }
            } label: {
                label
            }
            .id(identifier)
        }
    }
#endif
