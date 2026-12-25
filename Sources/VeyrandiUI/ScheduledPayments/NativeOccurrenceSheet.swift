#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOccurrenceSheet: View {
        let plan: EntityID<RepeatingPayment>
        let slot: FinancialDate
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        @State private var submission: NativeOccurrenceSubmission?
        @State private var approving: (prepared: NativeOccurrencePrepared, before: LedgerBook)?
        @State private var level: Level?
        @State private var confirmsApprove = false
        @State private var notPrepared = false

        enum Level: String, Identifiable {
            case postpone, record, link, change
            var id: String { rawValue }
        }

        @Figures private var figures
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var text: NativeRepeatingPaymentText {
            .init(locale: locale, hidden: hidden, figures: figures, today: today)
        }
        private var occurrence: NativeOccurrence? {
            guard let book = ledger.book, let today else { return nil }
            return NativeOccurrenceAgenda.occurrenceIfAvailable(plan: plan, slot: slot, in: book, asOf: today)
        }
        private var isIncome: Bool { occurrence?.isIncome == true }
        private var isBusy: Bool { submission?.isSubmitting != false || submission?.pending != nil }

        var body: some View {
            LumenList {
                if let occurrence {
                    facts(occurrence)
                    payments(occurrence)
                    actions(occurrence)
                }
                if notPrepared { Text.shell("Could not prepare this change. Check the account and the date.") }
                if let failure = submission?.failure {
                    NativeOccurrenceFailure(failure: failure) {
                        Task { if await submission?.retry(at: ledger.now()) == true { postApproval() } }
                    } discard: {
                        Task { if await submission?.clear() == .saved { postApproval() } }
                    }
                }
            }
            .accessibilityIdentifier("native.occurrence.sheet")
            .safeAreaInset(edge: .bottom) { NativeRecordUndoBanner() }
            .navigationTitle(Text.shell(isIncome ? "Planned income" : "Planned payment"))
            .toolbarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(submission?.pending != nil)
            .interactiveDismissDisabled(submission?.pending != nil)
            .task { if submission == nil { submission = NativeOccurrenceSubmission(ledger: ledger) } }
            .sheet(item: $level) { level in
                if let occurrence, let submission {
                    NativeOccurrenceLevel(
                        level: level, occurrence: occurrence, submission: submission, now: ledger.now())
                }
            }
            .confirmationDialog(
                Text.shell(isIncome ? "Approve this income?" : "Approve this payment?"), isPresented: $confirmsApprove,
                titleVisibility: .visible
            ) {
                Button {
                    Task { await approve() }
                } label: {
                    Text.shell("Approve")
                }
                .accessibilityIdentifier("native.occurrence.approve.confirm")
            } message: {
                if let occurrence {
                    Text(
                        verbatim: hidden
                            ? text.date(occurrence.dueDate)
                            : "\(occurrence.name), \(text.amount(occurrence)), \(text.date(occurrence.dueDate))")
                }
            }
        }

        @ViewBuilder private func facts(_ occurrence: NativeOccurrence) -> some View {
            Section {
                Text(verbatim: text.name(occurrence.name)).font(Font.allo(.body, weight: .medium))
                Label {
                    Text(verbatim: text.status(occurrence.status, income: isIncome))
                } icon: {
                    Image(systemName: text.symbol(occurrence.status))
                }
                .accessibilityIdentifier("native.occurrence.status")
                LabeledContent {
                    Text(verbatim: text.amount(occurrence)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Amount")
                }
                LabeledContent {
                    Text(verbatim: text.date(occurrence.dueDate)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Due date")
                }
                if occurrence.clampedFromDay != nil {
                    Text.shell("Moved to the last day of the month").font(Font.allo(.footnote)).foregroundStyle(
                        Lumen.secondaryInk)
                }
            }
        }

        @ViewBuilder private func payments(_ occurrence: NativeOccurrence) -> some View {
            if !occurrence.payments.isEmpty {
                Section {
                    ForEach(occurrence.payments, id: \.self) { payment in
                        if let event = ledger.book?.events.first(where: { $0.id == payment.event }) {
                            VStack(alignment: .leading) {
                                NativeTransactionRow(event: event)
                                if payment.coverage != nil {
                                    Button {
                                        Task { await unlink(payment, of: occurrence) }
                                    } label: {
                                        Text.shell("Unlink")
                                    }
                                    .buttonStyle(.actionCapsule)
                                    .disabled(isBusy)
                                    .accessibilityIdentifier("native.occurrence.unlink")
                                }
                            }
                        }
                    }
                } header: {
                    Text.shell(isIncome ? "Income" : "Payments")
                }
            }
        }

        @ViewBuilder private func actions(_ occurrence: NativeOccurrence) -> some View {
            if occurrence.isOpen {
                Section {
                    if occurrence.isDue, !occurrence.isEstimate, occurrence.payments.isEmpty {
                        Button {
                            confirmsApprove = true
                        } label: {
                            Text.shell("Approve")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.occurrence.approve")
                    }
                    if occurrence.unlinked.isPositive {
                        Button {
                            level = .record
                        } label: {
                            Text.shell(
                                occurrence.isDue ? (isIncome ? "Record income" : "Record payment") : "Record early")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.occurrence.record")
                    }
                }
                .disabled(isBusy)
                otherActions(occurrence)
            }
            restore(occurrence)
        }

        private func otherActions(_ occurrence: NativeOccurrence) -> some View {
            Section {
                if occurrence.unlinked.isPositive {
                    Button {
                        level = .link
                    } label: {
                        Text.shell("Link a record")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(hidden)
                    .accessibilityIdentifier("native.occurrence.link")
                }
                Button {
                    level = .postpone
                } label: {
                    Text.shell("Postpone")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.occurrence.postpone")
                if occurrence.payments.isEmpty {
                    Button {
                        level = .change
                    } label: {
                        Text.shell(isIncome ? "Change this income" : "Change this payment")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(hidden)
                    .accessibilityIdentifier("native.occurrence.change")
                    Button {
                        Task { await skip(occurrence) }
                    } label: {
                        Text.shell(isIncome ? "Skip this income" : "Skip this payment")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.occurrence.skip")
                }
            }
            .disabled(isBusy)
        }

    }

    extension NativeOccurrenceSheet {
        @ViewBuilder private func restore(_ occurrence: NativeOccurrence) -> some View {
            Section {
                if occurrence.status == .skipped {
                    Button {
                        Task { await undo(restoreValue) }
                    } label: {
                        Text.shell(isIncome ? "Restore this income" : "Restore this payment")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.occurrence.restore").nativeWriteControl()
                } else if occurrence.dueDate != slot, occurrence.payments.isEmpty {
                    Button {
                        Task { await undo(.override(plan: plan, slot: slot, previous: amountOnly(occurrence))) }
                    } label: {
                        Text(verbatim: Localizer(locale: locale)("Back to \(text.date(slot))"))
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.occurrence.back")
                }
                if let last = submission?.undo, !isDirectRestore(occurrence) {
                    Button {
                        Task { await undo(last) }
                    } label: {
                        Text.shell("Undo")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.occurrence.undo")
                }
            }
            .disabled(isBusy)
        }

        private var restoreValue: NativeOccurrenceUndo {
            if let last = submission?.undo, case .override = last { return last }
            return .override(plan: plan, slot: slot, previous: nil)
        }

        private func isDirectRestore(_ occurrence: NativeOccurrence) -> Bool {
            occurrence.status == .skipped || (occurrence.dueDate != slot && occurrence.payments.isEmpty)
        }

        private func amountOnly(_ occurrence: NativeOccurrence) -> CalendarOverride? {
            guard
                let override = ledger.book?.planning.repeatingPayments.first(where: { $0.payment.id == plan })?
                    .overrides.first(where: { $0.key.slot == slot }), let amount = override.amount
            else { return nil }
            return .init(key: occurrence.key, amount: amount)
        }

        private func stamp() -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.now())
        }

        private func run(_ prepare: (FinancialEngineRead) throws -> NativeOccurrencePrepared) async {
            guard let read = ledger.financialRead, let submission else { return }
            let prepared: NativeOccurrencePrepared
            do {
                prepared = try prepare(read)
            } catch {
                notPrepared = true
                return
            }
            notPrepared = false
            await submission.submit(prepared, at: ledger.now())
        }

        private func approve() async {
            guard let occurrence, let read = ledger.financialRead, let submission else { return }
            let prepared: NativeOccurrencePrepared
            do {
                prepared = try NativeOccurrenceCommands.approve(occurrence, read: read, stamp: stamp())
            } catch {
                notPrepared = true
                return
            }
            notPrepared = false
            approving = (prepared, read.ledger)
            if await submission.submit(prepared, at: ledger.now()) { postApproval() }
        }

        private func postApproval() {
            guard let sent = approving, let after = ledger.financialRead,
                let receipt = NativeOccurrenceApproval.receiptIfAvailable(
                    of: sent.prepared, before: sent.before, after: after)
            else { return }
            approving = nil
            undoNotice?.postApproval(receipt, income: isIncome)
        }

        private func skip(_ occurrence: NativeOccurrence) async {
            await run { try NativeOccurrenceCommands.skip(occurrence, read: $0, stamp: stamp()) }
        }

        private func unlink(_ payment: NativeOccurrencePayment, of occurrence: NativeOccurrence) async {
            await run { try NativeOccurrenceCommands.unlink(payment, of: occurrence, read: $0, stamp: stamp()) }
        }

        private func undo(_ value: NativeOccurrenceUndo) async {
            await run { try NativeOccurrenceCommands.undo(value, read: $0, stamp: stamp()) }
        }
    }
#endif
