#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeDebtRepaymentForm: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        private let locale: Locale
        @State private var input: NativeDebtRepaymentInput
        @State private var principal = ""
        @State private var interest = "0"
        @State private var fees = "0"
        @State private var prepared: NativeDebtRepaymentPrepared?
        @State private var capturedAt: Date?
        @State private var capturedRead: FinancialEngineRead?
        @State private var confirmed = false
        @State private var busy = false
        @State private var saved = false
        @State private var failed = false
        @State private var unknown = false
        @State private var askDiscard = false
        @State private var typed: Set<String> = []
        @FocusState private var focused: String?

        init(input: NativeDebtRepaymentInput, locale: Locale) {
            self.locale = locale; _input = State(initialValue: input)
        }
        var body: some View {
            NavigationStack {
                Group {
                    if saved {
                        LumenForm {
                            Text.shell("Repayment saved").accessibilityIdentifier("native.debt.payment.saved")
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                            .buttonStyle(.actionCapsule)
                            .accessibilityIdentifier("native.debt.payment.done")
                        }
                    } else {
                        editor
                    }
                }
                .navigationTitle(Text.shell("Record repayment")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }.disabled(busy || unknown)
                        }
                        if focused != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                                .accessibilityIdentifier("native.debt.payment.inputDone")
                            }
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: hidden) { _, _ in
                focused = nil; typed.removeAll()
            }
            .onChange(of: focused) { old, _ in if let old { typed.remove(old) } }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }
        private var editor: some View {
            LumenForm {
                if let prepared {
                    review(prepared)
                    confirmation(prepared)
                } else {
                    fields
                }
                if failed {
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
            }
            .accessibilityIdentifier("native.debt.payment.form")
            .safeAreaBar(edge: .bottom) {
                Button {
                    Task { await advance() }
                } label: {
                    Text.shell(unknown ? "Check save status" : prepared == nil ? "Review repayment" : "Save repayment")
                        .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .lumenPrimaryAction()
                .disabled(
                    busy || ledger.isSaving || ledger.isLoading
                        || (prepared == nil && (input.unit == nil || parsed == nil))
                        || !confirmationPermitsSave
                )
                .accessibilityIdentifier(prepared == nil ? "native.debt.payment.review" : "native.debt.payment.save")
                .padding()
            }
        }
        private var fields: some View {
            Section {
                Picker(selection: unit) {
                    Text.shell("Choose account").tag(Optional<String>.none)
                    ForEach(availableUnits, id: \.id) { value in
                        Text(verbatim: accountName(value)).tag(Optional(value.id.rawValue.uuidString))
                    }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityIdentifier("native.debt.payment.account")
                amount("Principal", text: $principal, id: "native.debt.payment.principal")
                amount("Interest", text: $interest, id: "native.debt.payment.interest")
                amount("Fee", text: $fees, id: "native.debt.payment.fees")
                DatePicker(selection: date, displayedComponents: .date) { Text.shell("Date") }
                Text.shell("This records a local repayment. It does not instruct a lender.").font(.footnote)
            }
            .disabled(busy)
        }
        private func amount(_ title: LocalizedStringKey, text: Binding<String>, id: String) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { !hidden || (focused == id && typed.contains(id)) ? text.wrappedValue : "" },
                        set: { value in
                            guard !hidden || focused == id else { return }; text.wrappedValue = value; typed.insert(id)
                        }
                    )
                ) { Text.shell(hidden ? "Amounts are hidden" : title).foregroundStyle(Lumen.secondaryInk) }
                .keyboardType(.decimalPad).focused($focused, equals: id).accessibilityIdentifier(id)
            } label: {
                Text.shell(title)
            }
        }
        private var unit: Binding<String?> {
            .init(
                get: { input.unit?.id.rawValue.uuidString },
                set: { value in
                    input.unit = value.flatMap(UUID.init(uuidString:)).map {
                        ScopedReference(spaceID: input.source.debt.metadata.spaceID, id: EntityID<AccountUnit>($0))
                    }
                })
        }
        private var availableUnits: [AccountUnit] {
            ledger.book?.units.filter { unit in
                unit.currency == input.source.debt.definition.principal.currency && unit.metadata.state.isActive
                    && ledger.book?.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
                        == true
            } ?? []
        }
        private func accountName(_ unit: AccountUnit) -> String {
            guard let book = capturedRead?.ledger ?? ledger.book else {
                return Localizer(locale: locale)("Unavailable")
            }
            return
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: unit.metadata.spaceID, id: unit.id), in: book, hidden: hidden, locale: locale))
                ?? Localizer(locale: locale)("Unavailable")
        }
        private var date: Binding<Date> {
            .init(
                get: { NativeFinancialDay.display(input.date) ?? Date() },
                set: {
                    if let day = NativeFinancialDay.from($0) { input.date = day }
                })
        }
        private var parsed: (Money, Money, Money)? {
            let currency = input.source.debt.definition.principal.currency
            guard let first = try? LocalizedMoneyInput.parse(principal, currency: currency, locale: locale),
                let second = try? LocalizedMoneyInput.parse(interest, currency: currency, locale: locale),
                let last = try? LocalizedMoneyInput.parse(fees, currency: currency, locale: locale)
            else { return nil }
            return (first, second, last)
        }
    }
    extension NativeDebtRepaymentForm {
        private var confirmationPermitsSave: Bool {
            prepared == nil
                || NativeDebtRepaymentConfirmation.permitsSave(
                    hidden: hidden, requiresCredit: prepared?.projection.requiresOverpaymentConfirmation == true,
                    affirmed: confirmed)
        }
        @ViewBuilder private func confirmation(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            let choice = NativeDebtRepaymentConfirmation.required(
                hidden: hidden, requiresCredit: prepared.projection.requiresOverpaymentConfirmation)
            if choice != .none {
                Toggle(isOn: $confirmed) {
                    Text.shell(
                        choice == .reviewedRepayment
                            ? "Confirm reviewed repayment" : "Confirm overpayment credit")
                }
                .disabled(busy || unknown)
                .accessibilityIdentifier("native.debt.payment.confirmation")
            }
        }

        private func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading, let read = ledger.financialRead else { return }
            busy = true; defer { busy = false }
            do {
                if prepared == nil {
                    guard let parsed else { return }
                    let instant = NativeFinancialDay.instant(referenceDate)
                    prepared = try NativeDebtRepaymentPreparation.prepare(
                        input, amounts: try .init(principal: parsed.0, interest: parsed.1, fees: parsed.2),
                        read: read, deviceID: ledger.deviceID, at: instant)
                    capturedAt = instant; capturedRead = read; focused = nil; failed = false; return
                }
                guard var review = prepared,
                    NativeDebtRepaymentConfirmation.permitsSave(
                        hidden: hidden, requiresCredit: review.projection.requiresOverpaymentConfirmation,
                        affirmed: confirmed)
                else { return }
                if review.projection.requiresOverpaymentConfirmation && !review.review.confirmedOverpayment {
                    guard confirmed, let instant = capturedAt, let parsed, let capturedRead else { return }
                    var confirmedInput = input; confirmedInput.confirmedOverpayment = true
                    review = try NativeDebtRepaymentPreparation.prepare(
                        confirmedInput, amounts: try .init(principal: parsed.0, interest: parsed.1, fees: parsed.2),
                        read: capturedRead, deviceID: ledger.deviceID, at: instant)
                    prepared = review
                }
                saved = await ledger.commit(
                    review.command, expectedBasis: review.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
                failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
            } catch { failed = true }
        }
        private func discard(close: Bool) async {
            guard !busy else { return }
            if let prepared {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: prepared.command.identity.operationID,
                    payloadDigest: prepared.command.identity.payloadDigest, expectedBasis: prepared.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: unknown = true; failed = true; return
                case .discarded: break
                }
            }
            guard close || (ledger.book?.capital.debts.contains(where: { $0.debt.id == input.source.debt.id }) == true)
            else {
                failed = true; return
            }
            if close {
                dismiss()
            } else if let day = NativeFinancialDay.current(referenceDate), let source = currentDebt {
                var fresh = NativeDebtRepaymentInput(
                    source: source, cutoff: day, timeZoneIdentifier: TimeZone.current.identifier)
                fresh.unit = input.unit; fresh.date = input.date; input = fresh
                prepared = nil; capturedAt = nil; capturedRead = nil; confirmed = false; failed = false; unknown = false
            }
        }
        private var currentDebt: DebtPlan? {
            ledger.book?.capital.debts.first { $0.debt.id == input.source.debt.id }
        }
        private func projectedCash(_ prepared: NativeDebtRepaymentPrepared) -> Money? {
            guard let balance = prepared.projection.balances.first(where: { $0.unit == input.unit }),
                case .anchored(let cash) = balance.basis
            else { return nil }
            return cash
        }
        private func review(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            Section {
                debtOwner(prepared)
                if let unit = availableUnits.first(where: { $0.id == input.unit?.id }) {
                    LabeledContent {
                        Text(verbatim: accountName(unit)).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Account")
                    }
                }
                original("Principal", prepared.review.settlement.settlement.amounts.principal)
                original("Interest", prepared.review.settlement.settlement.amounts.interest)
                original("Fee", prepared.review.settlement.settlement.amounts.fees)
                quantity(
                    "Remaining principal", prepared.projection.after.principal,
                    id: "native.debt.payment.review.remaining")
                quantity(
                    "Overpayment credit", prepared.projection.after.overpayment, id: "native.debt.payment.review.credit"
                )
                if let cash = projectedCash(prepared) {
                    original("Account balance after repayment", cash, id: "native.debt.payment.review.cash")
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
                if let day = NativeFinancialDay.display(input.date) {
                    LabeledContent {
                        Text(day, style: .date).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Date")
                    }
                }
            } header: {
                Text.shell("Review repayment").foregroundStyle(Color.primary)
            }
        }
        private func debtOwner(_ prepared: NativeDebtRepaymentPrepared) -> some View {
            Group {
                LabeledContent {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Debt")
                            : prepared.review.source.debt.definition.name
                    ).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Debt")
                }
                LabeledContent {
                    if hidden {
                        Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                    } else {
                        Text.shell(
                            prepared.review.source.debt.definition.direction == .owed
                                ? "Money I owe" : "Money owed to me"
                        ).foregroundStyle(Color.primary)
                    }
                } label: {
                    Text.shell("Direction")
                }
            }
        }
        private func original(_ title: LocalizedStringKey, _ value: Money, id: String = "") -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else {
                    Text(verbatim: Localizer(locale: locale).money(value)).monospacedDigit().foregroundStyle(
                        Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
        private func quantity(_ title: LocalizedStringKey, _ value: ExactQuantity, id: String) -> some View {
            let money: QuantizedMoney?
            if case .money(let currency) = value.unit {
                money = try? MoneyCalculations.quantize(value, using: .init(scale: currency.minorUnits))
            } else {
                money = nil
            }
            return LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money {
                    Text(
                        verbatim: (money.quantization.wasRounded ? "≈ " : "")
                            + Localizer(locale: locale).money(money.money)
                    ).foregroundStyle(Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(id)
        }
    }
#endif
