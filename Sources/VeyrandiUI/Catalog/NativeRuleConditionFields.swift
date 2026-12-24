#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRuleConditionFields: View {
        @Binding var input: NativeRuleConditionInput
        let book: LedgerBook
        var focused: FocusState<Bool>.Binding
        var body: some View {
            LumenPicker(selection: $input.kind) {
                ForEach(NativeRuleConditionInput.Kind.allCases, id: \.self) { value in
                    Text.shell(value.title).tag(value)
                }
            } label: {
                Text.shell("Condition")
            }
            .accessibilityIdentifier("native.rules.conditionKind.\(input.id.uuidString)")
            switch input.kind {
            case .payee: payeePicker
            case .account: accountPicker
            case .currency:
                TextField(text: $input.currency) { Text.shell("Currency code").foregroundStyle(Lumen.secondaryInk) }
                    .textInputAutocapitalization(.characters).autocorrectionDisabled().focused(focused)
            case .purpose:
                LumenPicker(selection: $input.purpose) {
                    ForEach(NativeRulePreparation.supportedPurposes, id: \.self) { value in
                        Text.shell(LocalizedStringKey(value.nativeTitle)).tag(value)
                    }
                } label: {
                    Text.shell("Record type")
                }
                .accessibilityIdentifier("native.rules.purpose")
            case .payeeContains:
                TextField(text: $input.text) { Text.shell("Payee name contains").foregroundStyle(Lumen.secondaryInk) }
                    .focused(focused).accessibilityIdentifier("native.rules.text")
                Text.shell("Name matching ignores case and accents.")
            }
        }
        private var payees: [Counterparty] {
            book.catalog.counterparties.filter { $0.metadata.state.isActive || $0.id == input.payee?.id }
        }
        private var accounts: [Account] {
            book.accounts.filter { $0.metadata.state.isActive || $0.id == input.account?.id }
        }
        private var payeePicker: some View {
            LumenPicker(selection: $input.payee) {
                Text.shell("Not set").tag(Optional<ScopedReference<Counterparty>>.none)
                ForEach(
                    payees,
                    id: \.id
                ) { value in
                    Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
                }
            } label: {
                Text.shell("Payee")
            }
            .accessibilityIdentifier("native.rules.payee")
        }
        private var accountPicker: some View {
            LumenPicker(selection: $input.account) {
                Text.shell("Not set").tag(Optional<ScopedReference<Account>>.none)
                ForEach(accounts, id: \.id) { value in
                    Text(verbatim: value.name).tag(Optional(ScopedReference(spaceID: book.spaceID, id: value.id)))
                }
            } label: {
                Text.shell("Account")
            }
        }
    }
#endif
