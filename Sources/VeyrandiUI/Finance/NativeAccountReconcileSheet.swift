#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAccountReconcileSheet: View {
        let unit: AccountUnit
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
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
                    inputSection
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
                .navigationTitle(Text.shell("Reconcile")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            if check?.differenceIfAvailable?.isZero ?? true {
                                Text.shell("Done")
                            } else {
                                Text.shell("Record adjustment")
                            }
                        }
                        .disabled((check == nil && pending == nil) || ledger.isSaving)
                        .accessibilityIdentifier("native.account.reconcile.save")
                    }
                }
            }
            .onAppear { date = ledger.instant(referenceDate) }
        }

        private var inputSection: some View {
            Section {
                DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
                TextField(text: $statementText) { Text.shell("Statement balance").foregroundStyle(Lumen.secondaryInk) }
                    .keyboardType(.decimalPad).monospacedDigit()
                    .accessibilityIdentifier("native.account.reconcile.statement")
            } footer: {
                Text(verbatim: unit.currency.code)
            }
            .disabled(pending != nil)
        }

        private func checkSection(balance: Money, difference: Money) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(balance)).monospacedDigit().foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Book balance")
                }
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(difference)).monospacedDigit()
                        .accessibilityIdentifier("native.account.reconcile.difference").foregroundStyle(
                            Lumen.secondaryInk)
                } label: {
                    Label {
                        Text.shell("Difference")
                    } icon: {
                        Image(systemName: difference.isZero ? "checkmark.circle" : "equal.circle")
                    }
                }
            } footer: {
                if difference.isZero {
                    Text.shell("The book matches the statement.")
                } else {
                    Text.shell("Record adjustment adds one record for the difference.")
                }
            }
        }

        private func save() async {
            guard !ledger.isSaving else { return }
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
#endif
