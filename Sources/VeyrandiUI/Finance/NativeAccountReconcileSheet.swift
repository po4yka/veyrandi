#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAccountReconcileSheet: View {
        let unit: AccountUnit
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @FocusState private var focused: Bool
        @State private var statementText = ""
        @State private var pending: (command: LedgerCommand, basis: CalculationReadBasis, at: Date)?
        @State private var date: Date
        @State private var failed = false

        init(unit: AccountUnit, now: Date) {
            self.unit = unit
            _date = State(initialValue: now)
        }

        private var reference: ScopedReference<AccountUnit> { .init(spaceID: unit.metadata.spaceID, id: unit.id) }

        private var check: Reconciliation? {
            guard let book = ledger.book, let day = NativeFinancialDay.from(date),
                let statement = LocalizedMoneyInput.money(statementText, currency: unit.currency, locale: locale)
            else { return nil }
            return book.reconcileIfAvailable(
                unit: reference, asOf: day, statement: statement, at: ledger.instant(referenceDate))
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    content
                }
                .lumenSheetTitle("Reconcile")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }.disabled(ledger.isSaving)
                    }
                    if focused {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                focused = false
                            } label: {
                                Text.shell("Done")
                            }
                        }
                    }
                }
                .safeAreaBar(edge: .bottom) {
                    if !hidden {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell(check?.differenceIfAvailable?.isZero ?? true ? "Done" : "Record adjustment")
                                .shellTintInk()
                                .font(Font.allo(.body, weight: .medium)).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .lumenPrimaryAction()
                        .disabled((check?.differenceIfAvailable == nil && pending == nil) || ledger.isSaving)
                        .accessibilityIdentifier("native.account.reconcile.save")
                        .padding()
                    }
                }
            }
            .interactiveDismissDisabled(ledger.isSaving)
            .onAppear { date = ledger.instant(referenceDate) }
        }

        @ViewBuilder private var content: some View {
            if hidden {
                Text.shell("Show amounts to compare the balances before you reconcile.")
                    .accessibilityIdentifier("native.account.reconcile.hidden")
            } else {
                inputSection
            }
            if let check, let difference = check.differenceIfAvailable, !hidden {
                checkSection(balance: check.ledger, difference: difference)
            }
            if let book = ledger.book, !hidden {
                NativeReconciliationHistory(
                    records: book.reconciliations.filter { $0.accountUnit == reference })
            }
            if failed {
                Text.shell(
                    ledger.failure == .unknownOutcome
                        ? "The outcome is not confirmed. Check the original receipt before retrying."
                        : "Changes were not saved"
                ).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var inputSection: some View {
            Section {
                DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
                LabeledContent {
                    HStack(spacing: 8) {
                        TextField(text: $statementText) { Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk) }
                            .keyboardType(.numbersAndPunctuation).monospacedDigit().multilineTextAlignment(.trailing)
                            .focused($focused)
                            .accessibilityLabel(Text.shell("Statement balance"))
                            .accessibilityIdentifier("native.account.reconcile.statement")
                        Text(verbatim: unit.currency.code)
                    }
                } label: {
                    Text.shell("Statement balance")
                }
                if !statementText.isEmpty && check == nil {
                    Text.shell("Check the statement balance and date.")
                }
            } header: {
                if let book = ledger.book,
                    let account = NativeAccountUnitLabel.textIfInBook(
                        for: reference, in: book, hidden: hidden, locale: locale)
                {
                    Text(verbatim: account)
                }
            }
            .disabled(pending != nil)
        }

        private func checkSection(balance: Money, difference: Money) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(balance)).monospacedDigit()
                        .fittedFigure().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Book balance")
                }
                VStack(spacing: 8) {
                    BalanceComparison(matches: difference.isZero)
                    Text(verbatim: Localizer(locale: locale).money(difference, signed: !difference.isZero))
                        .font(Lumen.figureFont(26, weight: .semibold, relativeTo: .title2))
                        .fittedFigure()
                        .accessibilityIdentifier("native.account.reconcile.difference")
                    Text.shell("Difference").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                }
                .frame(maxWidth: .infinity)
            } footer: {
                if difference.isZero {
                    Text.shell("The book matches the statement.")
                } else {
                    Text.shell("Record adjustment adds one record for the difference.")
                }
            }
        }

        private func save() async {
            guard !hidden, !ledger.isSaving else { return }
            if pending == nil {
                guard let check, let read = ledger.financialRead else { return }
                let stamp = ledger.instant(referenceDate)
                do {
                    let review = try NativeAccountManagement.reconcile(
                        reference, asOf: check.cutoff, statement: check.statement, book: read.ledger,
                        deviceID: ledger.deviceID, operationID: UUID(), at: stamp)
                    pending = (review.command, read.basis, stamp)
                } catch {
                    failed = true
                    return
                }
            }
            guard let pending else { return }
            if await ledger.commitOnce(pending.command, expectedBasis: pending.basis, at: pending.at) {
                dismiss()
            } else {
                failed = true
                if ledger.failure != .unknownOutcome { self.pending = nil }
            }
        }
    }

    private struct BalanceComparison: View {
        let matches: Bool
        @Environment(\.accessibilityReduceMotion) private var reduced

        var body: some View {
            ZStack {
                Capsule().frame(width: matches ? 0 : 78, height: 1)
                Circle().frame(width: 7, height: 7).offset(x: matches ? 0 : -44)
                Circle().strokeBorder(lineWidth: 2).frame(width: 14, height: 14)
                    .offset(x: matches ? 0 : 44)
            }
            .foregroundStyle(Lumen.secondaryInk)
            .animation(reduced ? nil : Motion.settle(Motion.fast), value: matches)
            .accessibilityHidden(true)
        }
    }
#endif
