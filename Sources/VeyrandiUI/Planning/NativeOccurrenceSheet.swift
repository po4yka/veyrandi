#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One payment of a rule. It reads the current book each time, so it shows the result of each command.
    struct NativeOccurrenceSheet: View {
        let plan: EntityID<RepeatingPayment>
        let slot: FinancialDate
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(NativeRecordUndoNotice.self) private var undoNotice: NativeRecordUndoNotice?
        @State private var submission: NativeOccurrenceSubmission?
        /// The Approve that this sheet sent last, with the book it was prepared on, until its Undo banner shows.
        @State private var approving: (prepared: NativeOccurrencePrepared, before: LedgerBook)?
        @State private var level: Level?
        @State private var confirmsApprove = false
        @State private var notPrepared = false

        enum Level: String, Identifiable {
            case postpone, record, link, change
            var id: String { rawValue }
        }

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }
        private var occurrence: NativeOccurrence? {
            guard let book = ledger.book, let today else { return nil }
            return try? NativeOccurrenceAgenda.occurrence(plan: plan, slot: slot, in: book, asOf: today)
        }
        private var isBusy: Bool { submission?.isSubmitting != false || submission?.pending != nil }

        var body: some View {
            List {
                if let occurrence {
                    facts(occurrence)
                    payments(occurrence)
                    actions(occurrence)
                }
                if notPrepared { Text.shell("Could not prepare this change. Check the account and the date.") }
                if let failure = submission?.failure {
                    NativeOccurrenceFailure(failure: failure) {
                        Task { if await submission?.retry(at: Date()) == true { postApproval() } }
                    } discard: {
                        // A discard can find that the command was saved after all.
                        Task { if await submission?.clear() == .saved { postApproval() } }
                    }
                }
            }
            .accessibilityIdentifier("native.occurrence.sheet")
            // The stack under this sheet shows the same notice, so Undo stays after the sheet closes.
            .safeAreaInset(edge: .bottom) { NativeRecordUndoBanner() }
            .navigationTitle(Text.shell("Planned payment"))
            .toolbarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(submission?.pending != nil)
            .interactiveDismissDisabled(submission?.pending != nil)
            .task { if submission == nil { submission = NativeOccurrenceSubmission(ledger: ledger) } }
            .sheet(item: $level) { level in
                if let occurrence, let submission {
                    NativeOccurrenceLevel(level: level, occurrence: occurrence, submission: submission)
                }
            }
            .confirmationDialog(
                Text.shell("Approve this payment?"), isPresented: $confirmsApprove, titleVisibility: .visible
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
                            : "\(occurrence.name), \(text.money(occurrence.amount)), \(text.date(occurrence.dueDate))")
                }
            }
        }

        @ViewBuilder private func facts(_ occurrence: NativeOccurrence) -> some View {
            Section {
                Text(verbatim: text.name(occurrence.name)).font(.headline)
                Label {
                    Text(verbatim: text.status(occurrence.status))
                } icon: {
                    Image(systemName: text.symbol(occurrence.status))
                }
                .accessibilityIdentifier("native.occurrence.status")
                LabeledContent {
                    Text(verbatim: text.amount(occurrence))
                } label: {
                    Text.shell("Amount")
                }
                LabeledContent {
                    Text(verbatim: text.date(occurrence.dueDate))
                } label: {
                    Text.shell("Due date")
                }
                if occurrence.clampedFromDay != nil {
                    Text.shell("Moved to the last day of the month").font(.footnote).foregroundStyle(.secondary)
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
                                    .buttonStyle(.borderless)
                                    .disabled(isBusy)
                                    .accessibilityIdentifier("native.occurrence.unlink")
                                }
                            }
                        }
                    }
                } header: {
                    Text.shell("Payments")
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
                            Text.shell(occurrence.isDue ? "Record payment" : "Record early")
                        }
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
                    .disabled(hidden)
                    .accessibilityIdentifier("native.occurrence.link")
                }
                Button {
                    level = .postpone
                } label: {
                    Text.shell("Postpone")
                }
                .accessibilityIdentifier("native.occurrence.postpone")
                if occurrence.payments.isEmpty {
                    Button {
                        level = .change
                    } label: {
                        Text.shell("Change this payment")
                    }
                    .disabled(hidden)
                    .accessibilityIdentifier("native.occurrence.change")
                    Button {
                        Task { await skip(occurrence) }
                    } label: {
                        Text.shell("Skip this payment")
                    }
                    .accessibilityIdentifier("native.occurrence.skip")
                }
            }
            .disabled(isBusy)
        }

    }

    extension NativeOccurrenceSheet {
        /// The way back stays here after the sheet closes: `Restore`, `Back to`, and Undo right after a change.
        @ViewBuilder private func restore(_ occurrence: NativeOccurrence) -> some View {
            Section {
                if occurrence.status == .skipped {
                    Button {
                        Task { await undo(restoreValue) }
                    } label: {
                        Text.shell("Restore this payment")
                    }
                    .accessibilityIdentifier("native.occurrence.restore").nativeWriteControl()
                } else if occurrence.dueDate != slot, occurrence.payments.isEmpty {
                    Button {
                        Task { await undo(.override(plan: plan, slot: slot, previous: amountOnly(occurrence))) }
                    } label: {
                        Text(verbatim: Localizer(locale: locale)("Back to \(text.date(slot))"))
                    }
                    .accessibilityIdentifier("native.occurrence.back")
                }
                if let last = submission?.undo, !isDirectRestore(occurrence) {
                    Button {
                        Task { await undo(last) }
                    } label: {
                        Text.shell("Undo")
                    }
                    .accessibilityIdentifier("native.occurrence.undo")
                }
            }
            .disabled(isBusy)
        }

        /// Right after a skip, its Undo also brings back an earlier change to this payment.
        private var restoreValue: NativeOccurrenceUndo {
            if let last = submission?.undo, case .override = last { return last }
            return .override(plan: plan, slot: slot, previous: nil)
        }

        /// Restore and Back already undo a skip and a new date, so a second button adds nothing.
        private func isDirectRestore(_ occurrence: NativeOccurrence) -> Bool {
            occurrence.status == .skipped || (occurrence.dueDate != slot && occurrence.payments.isEmpty)
        }

        /// A changed amount stays when the date goes back.
        private func amountOnly(_ occurrence: NativeOccurrence) -> CalendarOverride? {
            guard
                let override = ledger.book?.planning.repeatingPayments.first(where: { $0.payment.id == plan })?
                    .overrides.first(where: { $0.key.slot == slot }), let amount = override.amount
            else { return nil }
            return .init(key: occurrence.key, amount: amount)
        }

        private func stamp() -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: Date())
        }

        private func run(_ prepare: (FinancialEngineRead) throws -> NativeOccurrencePrepared) async {
            guard let read = ledger.financialRead, let submission else { return }
            guard let prepared = try? prepare(read) else { notPrepared = true; return }
            notPrepared = false
            await submission.submit(prepared, at: Date())
        }

        private func approve() async {
            guard let occurrence, let read = ledger.financialRead, let submission else { return }
            guard let prepared = try? NativeOccurrenceCommands.approve(occurrence, read: read, stamp: stamp()) else {
                notPrepared = true
                return
            }
            notPrepared = false
            approving = (prepared, read.ledger)
            if await submission.submit(prepared, at: Date()) { postApproval() }
        }

        /// Shows the Undo banner of the Approve that the ledger now holds. A retry of a failed Approve reaches it
        /// too. The receipt refuses any other saved command, so no other change gets this banner.
        private func postApproval() {
            guard let sent = approving, let after = ledger.financialRead,
                let receipt = try? NativeOccurrenceApproval.receipt(
                    of: sent.prepared, before: sent.before, after: after)
            else { return }
            approving = nil
            undoNotice?.postApproval(receipt)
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
