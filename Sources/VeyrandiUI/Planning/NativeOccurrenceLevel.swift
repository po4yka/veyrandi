#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One level of the occurrence sheet: Postpone, Record, Link or Change this payment.
    struct NativeOccurrenceLevel: View {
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

    }

    extension NativeOccurrenceLevel {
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
