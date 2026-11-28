#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDebtForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        private let locale: Locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @State var input: NativeDebtInput
        @State private var principalText = ""
        @State private var terms: NativeDebtTermDraft
        @State private var pending: NativeDebtPrepared?
        @State private var saved = false
        @State private var busy = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @State private var nameDisplay = NativeRetainedNameInput()
        @State private var typed = false
        @FocusState private var focused: String?

        init(input: NativeDebtInput, locale: Locale) {
            _input = State(initialValue: input); self.locale = locale
            _terms = State(initialValue: NativeDebtTermDraft(input: input, locale: locale))
            _principalText = State(
                initialValue: input.original?.debt.definition.principal.amount.decimalValue.formatted(
                    .number.locale(locale).grouping(.never)
                        .precision(.fractionLength(input.currency?.minorUnits ?? 2))) ?? "")
        }

        var body: some View {
            NavigationStack {
                Group {
                    if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell(input.original == nil ? "New debt" : "Edit debt"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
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
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in
                typed = false; nameDisplay.reset()
            }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = false; nameDisplay.reset()
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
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
                    Picker(selection: direction) {
                        Text.shell("Choose direction").tag(Optional<DebtDirection>.none)
                        Text.shell("Money I owe").tag(Optional(DebtDirection.owed))
                        Text.shell("Money owed to me").tag(Optional(DebtDirection.receivable))
                    } label: {
                        Text.shell("Direction")
                    }
                    .disabled(settled).accessibilityIdentifier("native.debt.direction")
                    Picker(selection: currency) {
                        Text.shell("Choose currency").tag(Optional<String>.none)
                        NativeCurrencyOptions(identifier: "native.debt.currency")
                    } label: {
                        Text.shell("Currency")
                    }
                    .disabled(input.original != nil).accessibilityIdentifier("native.debt.currency")
                    Picker(selection: accrual) {
                        Text.shell("Choose accrual policy").tag(DebtAccrualPolicy?.none)
                        Text.shell("Interest-free").tag(Optional(DebtAccrualPolicy.interestFree))
                        Text.shell("Interest-bearing").tag(Optional(DebtAccrualPolicy.datedTerms))
                    } label: {
                        Text.shell("Accrual policy")
                    }
                    .disabled(settled)
                    .accessibilityIdentifier("native.debt.accrual")
                    principalField.disabled(settled)
                    DatePicker(selection: opened, displayedComponents: .date) { Text.shell("Opened on") }
                        .disabled(settled)
                    Text.shell("Saving a debt does not change account cash.").font(.footnote)
                }
                .disabled(busy || pending != nil)
                Group {
                    NativeDebtTermFields(
                        input: $input, draft: $terms, focused: $focused, linkableUnits: linkableUnits,
                        settled: settled)
                }
                .disabled(busy || pending != nil)
                if failed { failureRows }
            }
            .accessibilityIdentifier("native.debt.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    Task { await save() }
                } label: {
                    Text.shell(unknown ? "Check save status" : pending == nil ? "Save" : "Retry original save")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(
                    busy || ledger.isLoading || ledger.isSaving
                        || (pending == nil && (principal == nil || composed == nil))
                )
                .accessibilityIdentifier("native.debt.save").padding()
            }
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
                ) { Text.shell(hidden ? "Amounts are hidden" : "Principal").foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.decimalPad).focused($focused, equals: "native.debt.principal").accessibilityIdentifier(
                    "native.debt.principal")
            } label: {
                Text.shell("Principal")
            }
        }
        private var principal: Money? {
            guard let currency = input.currency else { return nil }
            return LocalizedMoneyInput.money(principalText, currency: currency, locale: locale)
        }
        private var direction: Binding<DebtDirection?> {
            .init(get: { hidden ? nil : input.direction }, set: { input.direction = $0 })
        }
        private var currency: Binding<String?> {
            .init(get: { input.currency?.code }, set: { input.currency = $0.flatMap { Currency(isoCode: $0) } })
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
        private var settled: Bool {
            input.original?.settlements.contains { $0.settlement.metadata.state.hasFinancialEffect } ?? false
        }
        private var linkableUnits: [(unit: AccountUnit, name: String)] {
            guard let book = ledger.book, let currency = input.currency else { return [] }
            return book.units.compactMap { unit in
                guard unit.currency == currency, unit.metadata.state.isActive,
                    let account = book.accounts.first(where: {
                        $0.id == unit.account.id && $0.type == .credit && $0.metadata.state.isActive
                    })
                else { return nil }
                return (unit, hidden ? Localizer(locale: locale)("Account") : account.name)
            }
        }
        private var opened: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.opened) ?? Date() },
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
                        composed, principal: principal, read: read, deviceID: ledger.deviceID, at: Date())
                }
                guard let pending else { return }
                saved = await ledger.commit(pending.command, expectedBasis: pending.expectedBasis, at: Date())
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
                let old = input
                let current = old.original.map { plan in
                    ledger.book?.capital.debts.first { $0.debt.id == plan.debt.id } ?? plan
                }
                if let original = current, var fresh = editInput(original) {
                    fresh.name = old.name; fresh.direction = old.direction; fresh.currency = old.currency
                    fresh.opened = old.opened; fresh.policy = old.policy; fresh.annualRate = old.annualRate
                    fresh.repayment = old.repayment; fresh.linkedUnit = old.linkedUnit; input = fresh
                } else if old.original == nil {
                    var fresh = NativeDebtInput(spaceID: old.spaceID, opened: old.opened)
                    fresh.name = old.name; fresh.direction = old.direction; fresh.currency = old.currency
                    fresh.policy = old.policy; fresh.annualRate = old.annualRate
                    fresh.repayment = old.repayment; fresh.linkedUnit = old.linkedUnit; input = fresh
                }
            }
        }

        private func editInput(_ plan: DebtPlan) -> NativeDebtInput? {
            do {
                return try NativeDebtInput(editing: plan)
            } catch {
                NativeFailureLog.record("debt form refresh", error)
                return nil
            }
        }
    }
#endif
