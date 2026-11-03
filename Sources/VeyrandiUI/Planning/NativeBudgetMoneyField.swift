#if os(iOS)
    import SwiftUI

    /// A money field of the budget editor. In hidden mode it shows no saved text; it shows only what the person
    /// typed while the field has focus.
    struct NativeBudgetMoneyField: View {
        let label: Text
        @Binding var text: String
        let identifier: String
        var focused: FocusState<String?>.Binding
        @Binding var typedFields: Set<String>
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: {
                            !hidden || (focused.wrappedValue == identifier && typedFields.contains(identifier))
                                ? text : ""
                        },
                        set: { value in
                            guard !hidden || focused.wrappedValue == identifier else { return }
                            typedFields.insert(identifier); text = value
                        })
                ) { label }
                .keyboardType(.numbersAndPunctuation).autocorrectionDisabled().multilineTextAlignment(.trailing)
                .focused(focused, equals: identifier).accessibilityIdentifier(identifier)
            } label: {
                label
            }
            .id(identifier)
        }
    }
#endif
