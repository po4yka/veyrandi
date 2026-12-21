#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDebtForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dynamicTypeSize) private var typeSize
        @Environment(\.dismiss) private var dismiss
        private let locale: Locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @State var input: NativeDebtInput
        @State private var drafts = NativeCurrencyDraft<(String, String, String)>()
        @State private var principalText = ""
        @State private var terms: NativeDebtTermDraft
        @State private var untouched: Draft
        @State private var moreDetails: Bool
        @State private var pending: NativeDebtPrepared?
        @State private var saved = false
        @State private var busy = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var typed = false
        @FocusState private var focused: String?

        private struct Draft: Equatable {
            let input: NativeDebtInput
            let principal: String
            let terms: NativeDebtTermDraft
        }

        init(input: NativeDebtInput, locale: Locale, now: Date) {
            let terms = NativeDebtTermDraft(input: input, locale: locale, now: now)
            let principal =
                input.originalPrincipal?.amount.decimalValue.formatted(
                    .number.locale(locale).grouping(.never)
                        .precision(.fractionLength(input.currency?.minorUnits ?? 2))) ?? ""
            _input = State(initialValue: input); self.locale = locale
            _terms = State(initialValue: terms)
            _principalText = State(initialValue: principal)
            _untouched = State(initialValue: .init(input: input, principal: principal, terms: terms))
            _moreDetails = State(
                initialValue: input.currency == nil || input.policy?.accrual == .datedTerms
                    || input.repayment != .none || input.linkedUnit != nil)
        }

        private var changed: Bool {
            pending != nil || untouched != .init(input: input, principal: principalText, terms: terms)
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell(input.isNew ? "New debt" : "Edit debt"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                if changed { askDiscard = true } else { dismiss() }
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || unknown)
                        }
                        if focused != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                .accessibilityIdentifier("native.debt.inputDone")
                            }
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved && (changed || busy || unknown))
            .onChange(of: input.currency) { old, new in
                focused = nil
                (principalText, terms.openingFees, terms.minimum) = drafts.change(
                    from: old, to: new, current: (principalText, terms.openingFees, terms.minimum), empty: ("", "", ""))
            }
            .onChange(of: focused) { _, _ in
                typed = false; nameDisplay.reset()
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = false; nameDisplay.reset()
            }
            .alert(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard() }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }

        @ViewBuilder
        private var failureRows: some View {
            Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
            if !unknown {
                Button {
                    Task { await discard(close: false) }
                } label: {
                    Text.shell("Review again")
                }
                .buttonStyle(.actionCapsule)
            }
        }

        private var editor: some View {
            LumenForm {
                Section {
                    TextField(text: nameText) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                        .focused($focused, equals: "native.debt.name").accessibilityIdentifier("native.debt.name")
                    principalField.disabled(input.isSettled)
                    DatePicker(selection: opened, displayedComponents: .date) { Text.shell("Date") }
                        .disabled(input.isSettled)
                    directionPicker
                } footer: {
                    Text.shell(issue ?? "Account balances stay unchanged.").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk)
                }
                .disabled(busy || pending != nil)
                Section {
                    DisclosureGroup(isExpanded: $moreDetails) {
                        currencyAndInterest
                        NativeDebtTermFields(
                            input: $input, draft: $terms, focused: $focused, linkableUnits: linkableUnits,
                            settled: input.isSettled)
                    } label: {
                        Text.shell("More details").accessibilityIdentifier("native.debt.moreDetails")
                    }
                }
                .disabled(busy || pending != nil)
                if !hidden, input.policy?.accrual == .datedTerms, let principal, principal.isPositive, let composed {
                    NativeDebtOpening(principal: principal, input: composed)
                }
                if failed { failureRows }
                if typeSize.isAccessibilitySize { saveButton }
            }
            .accessibilityIdentifier("native.debt.form")
            .safeAreaBar(edge: .bottom) {
                if !typeSize.isAccessibilitySize && (focused == nil || issue == nil) { saveButton }
            }
        }

        private var saveButton: some View {
            Button {
                Task { await save() }
            } label: {
                Text.shell(unknown ? "Check save status" : pending == nil ? "Save" : "Retry original save")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(
                busy || ledger.isLoading || ledger.isSaving
                    || (pending == nil && issue != nil)
            )
            .accessibilityIdentifier("native.debt.save").padding()
        }
    }

    extension NativeDebtForm {
        private var directionPicker: some View {
            Picker(selection: direction) {
                Text.shell(direction.wrappedValue == nil && input.direction != nil ? "Selected" : "Choose").tag(
                    Optional<DebtDirection>.none)
                Text.shell("Money I owe").tag(Optional(DebtDirection.owed))
                Text.shell("Owed to me").tag(Optional(DebtDirection.receivable))
            } label: {
                Text.shell("Who owes")
            }
            .disabled(input.isSettled).accessibilityIdentifier("native.debt.direction")
        }

        @ViewBuilder private var currencyAndInterest: some View {
            Picker(selection: currency) {
                Text.shell("Choose").tag(Optional<String>.none)
                NativeCurrencyOptions(identifier: "native.debt.currency")
            } label: {
                Text.shell("Currency")
            }
            .disabled(!input.isNew).accessibilityIdentifier("native.debt.currency")
            Picker(selection: accrual) {
                Text.shell("No interest").tag(Optional(DebtAccrualPolicy.interestFree))
                Text.shell("With interest").tag(Optional(DebtAccrualPolicy.datedTerms))
            } label: {
                Text.shell("Interest")
            }
            .disabled(input.isSettled)
            .accessibilityIdentifier("native.debt.accrual")
        }

        private var nameText: Binding<String> {
            Binding(
                get: { nameDisplay.text(input.name, hidden: hidden, focused: focused == "native.debt.name") },
                set: { value in
                    guard
                        let replacement = nameDisplay.replace(
                            value, hidden: hidden, focused: focused == "native.debt.name")
                    else { return }
                    input.name = replacement
                })
        }

        private var principalField: some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == "native.debt.principal" && typed) ? principalText : "" },
                        set: { value in
                            guard !hidden || focused == "native.debt.principal" else { return }
                            principalText = value
                            typed = true
                        }
                    )
                ) { NativeDebtFieldPrompt(hidden: hidden) }
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).foregroundStyle(Color.primary)
                .accessibilityLabel(Text.shell("Debt amount")).focused($focused, equals: "native.debt.principal")
                .accessibilityIdentifier(
                    "native.debt.principal")
            } label: {
                HStack(spacing: 4) {
                    Text.shell("Debt amount")
                    if let code = input.currency?.code {
                        Text(verbatim: code).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
        }
    }

    extension NativeDebtForm {
        private var issue: LocalizedStringKey? {
            if input.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter a name." }
            if input.direction == nil { return "Choose who owes the money." }
            if input.currency == nil { return "Choose currency" }
            guard let principal, principal.isPositive else { return "Enter an amount above zero." }
            return composed == nil ? "Check the interest, fees and payment terms." : nil
        }

        private var principal: Money? {
            guard let currency = input.currency else { return nil }
            return LocalizedMoneyInput.money(principalText, currency: currency, locale: locale)
        }
        private var direction: Binding<DebtDirection?> {
            .init(get: { hidden && !input.isNew ? nil : input.direction }, set: { input.direction = $0 })
        }
        private var currency: Binding<String?> {
            .init(
                get: { input.currency?.code }, set: { input.selectCurrency($0.flatMap(Currency.init(supportedCode:))) })
        }
        private var accrual: Binding<DebtAccrualPolicy?> {
            .init(
                get: { input.policy?.accrual },
                set: { value in
                    input.policy = value.map {
                        .init(dayCount: input.policy?.dayCount ?? .actual365, accrual: $0)
                    }
                })
        }
        private var composed: NativeDebtInput? { terms.applied(to: input, locale: locale) }
    }

    extension NativeDebtForm {
        private var linkableUnits: [(unit: AccountUnit, name: String)] {
            guard let book = ledger.book, let currency = input.currency else { return [] }
            return book.units.compactMap { unit in
                guard unit.currency == currency, unit.metadata.state.isActive,
                    let account = book.accounts.first(where: {
                        $0.id == unit.account.id && $0.type == .credit && $0.metadata.state.isActive
                    })
                else { return nil }
                guard hidden else { return (unit, account.name) }
                guard
                    let label = NativeAccountUnitLabel.textIfInBook(
                        for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: true, locale: locale)
                else { return nil }
                return (unit, label)
            }
        }
        private var opened: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.opened) ?? ledger.now() },
                set: {
                    if let day = NativeFinancialDay.from($0) { input.opened = day }
                })
        }
        private var completion: some View {
            LumenForm {
                Text.shell("Debt saved").accessibilityIdentifier("native.debt.saved")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.debt.done")
            }
        }
    }

    extension NativeDebtForm {
        private func save() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return }
            focused = nil; nameDisplay.reset()
            busy = true; defer { busy = false }
            do {
                if pending == nil {
                    guard let principal, let composed else { return }
                    pending = try NativeDebtPreparation.prepare(
                        composed, principal: principal, read: read, deviceID: ledger.deviceID, at: ledger.now())
                }
                guard let pending else { return }
                saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: ledger.now())
                failed = !saved; unknown = ledger.failure == .unknownOutcome && !saved
            } catch { failed = true }
        }
        private func discard(close: Bool = true) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil
                }
            }
            failed = false; unknown = false
            if close {
                dismiss()
            } else {
                input = input.continued(among: ledger.book?.capital.debts ?? [])
            }
        }
    }
#endif
