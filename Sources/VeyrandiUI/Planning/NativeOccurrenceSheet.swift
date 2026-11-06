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
        @State private var submission: NativeOccurrenceSubmission?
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
                        Task { await submission?.retry(at: Date()) }
                    } discard: {
                        Task { await submission?.clear() }
                    }
                }
            }
            .accessibilityIdentifier("native.occurrence.sheet")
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
                    Text(verbatim: hidden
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
                    Button {
                        level = .record
                    } label: {
                        Text.shell(occurrence.isDue ? "Record payment" : "Record early")
                    }
                    .accessibilityIdentifier("native.occurrence.record")
                }
                .disabled(isBusy)
                Section {
                    Button {
                        level = .link
                    } label: {
                        Text.shell("Link a record")
                    }
                    .disabled(hidden)
                    .accessibilityIdentifier("native.occurrence.link")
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
            restore(occurrence)
        }

        /// The way back stays here after the sheet closes: `Restore`, `Back to`, and Undo right after a change.
        @ViewBuilder private func restore(_ occurrence: NativeOccurrence) -> some View {
            Section {
                if occurrence.status == .skipped {
                    Button {
                        Task { await undo(restoreValue) }
                    } label: {
                        Text.shell("Restore this payment")
                    }
                    .accessibilityIdentifier("native.occurrence.restore")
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
            guard let override = ledger.book?.planning.repeatingPayments.first(where: { $0.payment.id == plan })?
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
            guard let occurrence else { return }
            await run { try NativeOccurrenceCommands.approve(occurrence, read: $0, stamp: stamp()) }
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

    /// One level of the occurrence sheet: Postpone, Record, Link or Change this payment.
    private struct NativeOccurrenceLevel: View {
        let level: NativeOccurrenceSheet.Level
        let occurrence: NativeOccurrence
        let submission: NativeOccurrenceSubmission
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var amountText = ""
        @State private var date = Date()
        @State private var chosenRecord: EntityID<LedgerEvent>?
        @State private var savedEarlier = false
        @State private var invalid = false
        @State private var typedFields: Set<String> = []
        @FocusState private var focus: String?

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }
        private var candidates: [NativeOccurrenceLinkCandidate] {
            guard let book = ledger.book else { return [] }
            return (try? NativeOccurrenceAgenda.linkCandidates(for: occurrence, in: book)) ?? []
        }

        var body: some View {
            NavigationStack {
                Form {
                    switch level {
                    case .postpone: postpone
                    case .record: record
                    case .link: link
                    case .change: change
                    }
                    if invalid { Text.shell("Check the amount and the date.") }
                    if savedEarlier { Text.shell("The earlier save went through. Check the values.") }
                    if let failure = submission.failure {
                        NativeOccurrenceFailure(failure: failure) {
                            Task { if await submission.retry(at: Date()) { dismiss() } }
                        } discard: {
                            Task { if await submission.clear() == .saved { dismiss() } }
                        }
                    }
                }
                .navigationTitle(Text.shell(title))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            Task { if await submission.abandon() { dismiss() } }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(submission.isSubmitting)
                    }
                    if level != .postpone {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                Task { await save() }
                            } label: {
                                Text.shell("Save")
                            }
                            .disabled(submission.isSubmitting || (level == .link && chosenRecord == nil))
                            .accessibilityIdentifier("native.occurrence.level.save")
                        }
                    }
                }
            }
            .interactiveDismissDisabled(submission.pending != nil)
            .task { load() }
        }

        private var title: LocalizedStringKey {
            switch level {
            case .postpone: "Postpone"
            case .record: occurrence.isDue ? "Record payment" : "Record early"
            case .link: "Link a record"
            case .change: "Change this payment"
            }
        }

        @ViewBuilder private var postpone: some View {
            Section {
                Button {
                    Task { await moveBy(days: 1) }
                } label: {
                    Text.shell("Tomorrow")
                }
                .accessibilityIdentifier("native.occurrence.postpone.tomorrow")
                Button {
                    Task { await moveBy(days: 7) }
                } label: {
                    Text.shell("In a week")
                }
                .accessibilityIdentifier("native.occurrence.postpone.week")
            }
            Section {
                if let day = NativeFinancialDay.from(date) {
                    NativeBudgetDatePicker(title: "On a date", selection: $date, day: day)
                }
                Button {
                    Task { await moveToDate() }
                } label: {
                    Text.shell("Postpone")
                }
                .accessibilityIdentifier("native.occurrence.postpone.date")
            }
        }

        @ViewBuilder private var record: some View {
            NativeBudgetMoneyField(
                label: Text.shell("Amount"), text: $amountText, identifier: "native.occurrence.amount",
                focused: $focus, typedFields: $typedFields)
            if let day = NativeFinancialDay.from(date) {
                NativeBudgetDatePicker(title: "Date", selection: $date, day: day)
            }
        }

        @ViewBuilder private var link: some View {
            if candidates.isEmpty {
                Text.shell("No record to link").accessibilityIdentifier("native.occurrence.link.empty")
            }
            ForEach(candidates) { candidate in
                Button {
                    chosenRecord = candidate.id
                    let amount =
                        candidate.free.amount < occurrence.remaining.amount ? candidate.free : occurrence.remaining
                    amountText = LocalizedMoneyInput.text(amount, locale: locale)
                } label: {
                    HStack {
                        NativeTransactionRow(event: candidate.event)
                        if chosenRecord == candidate.id {
                            Image(systemName: "checkmark").accessibilityLabel(Text.shell("Selected"))
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("native.occurrence.candidate.\(candidate.id.rawValue.uuidString)")
            }
            if chosenRecord != nil {
                NativeBudgetMoneyField(
                    label: Text.shell("Amount to link"), text: $amountText, identifier: "native.occurrence.amount",
                    focused: $focus, typedFields: $typedFields)
            }
        }

        @ViewBuilder private var change: some View {
            NativeBudgetMoneyField(
                label: Text.shell("Amount"), text: $amountText, identifier: "native.occurrence.amount",
                focused: $focus, typedFields: $typedFields)
            if let day = NativeFinancialDay.from(date) {
                NativeBudgetDatePicker(title: "Due date", selection: $date, day: day)
            }
        }

        private func load() {
            switch level {
            case .postpone:
                let base = max(today ?? occurrence.dueDate, occurrence.dueDate)
                date = (try? base.adding(days: 1)).flatMap(NativeFinancialDay.display) ?? Date()
            case .record:
                amountText = hidden ? "" : LocalizedMoneyInput.text(occurrence.remaining, locale: locale)
                date = referenceDate ?? Date()
            case .change:
                amountText = hidden ? "" : LocalizedMoneyInput.text(occurrence.amount, locale: locale)
                date = NativeFinancialDay.display(occurrence.dueDate) ?? Date()
            case .link: break
            }
        }

        private func stamp() -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: Date())
        }

        /// Counts from the later of today and the due date, so the new date is always after the due date.
        private func moveBy(days: Int) async {
            let base = max(today ?? occurrence.dueDate, occurrence.dueDate)
            guard let target = try? base.adding(days: days) else { return }
            await move(to: target)
        }

        private func moveToDate() async {
            guard let target = NativeFinancialDay.from(date) else { return }
            await move(to: target)
        }

        /// A new command replaces one that failed. Returns false when the sheet has nothing more to do.
        private func clearFailedCommand() async -> Bool {
            savedEarlier = false
            switch await submission.clear() {
            case .cleared: return true
            case .saved: savedEarlier = true; return false
            case .blocked: return false
            }
        }

        private func move(to target: FinancialDate) async {
            guard await clearFailedCommand() else { return }
            guard let read = ledger.financialRead,
                let prepared = try? NativeOccurrenceCommands.postpone(
                    occurrence, to: target, read: read, stamp: stamp())
            else { invalid = true; return }
            invalid = false
            if await submission.submit(prepared, at: Date()) { dismiss() }
        }

        private func save() async {
            guard await clearFailedCommand() else { return }
            guard let read = ledger.financialRead,
                let amount = try? LocalizedMoneyInput.parse(
                    amountText, currency: occurrence.amount.currency, locale: locale),
                let prepared = prepared(amount: amount, read: read)
            else { invalid = true; return }
            invalid = false
            if await submission.submit(prepared, at: Date()) { dismiss() }
        }

        private func prepared(amount: Money, read: FinancialEngineRead) -> NativeOccurrencePrepared? {
            let day = NativeFinancialDay.from(date)
            switch level {
            case .record:
                guard let day else { return nil }
                return try? NativeOccurrenceCommands.record(
                    occurrence, amount: amount, on: day, read: read, stamp: stamp())
            case .link:
                guard let chosenRecord else { return nil }
                return try? NativeOccurrenceCommands.link(
                    occurrence, record: chosenRecord, amount: amount, read: read, stamp: stamp())
            case .change:
                guard let day else { return nil }
                return try? NativeOccurrenceCommands.change(
                    occurrence, amount: amount, dueDate: day, read: read, stamp: stamp())
            case .postpone: return nil
            }
        }
    }
#endif
