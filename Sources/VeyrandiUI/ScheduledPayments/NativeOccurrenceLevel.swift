#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @State private var date: Date
        @State private var chosenRecord: EntityID<LedgerEvent>?
        @State private var savedEarlier = false
        @State private var invalid = false
        @State private var typedFields: Set<String> = []
        @FocusState private var focus: String?

        init(
            level: NativeOccurrenceSheet.Level, occurrence: NativeOccurrence, submission: NativeOccurrenceSubmission,
            now: Date
        ) {
            self.level = level; self.occurrence = occurrence; self.submission = submission
            _date = State(initialValue: now)
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }
        private var candidates: [NativeOccurrenceLinkCandidate] {
            guard let book = ledger.book else { return [] }
            return NativeOccurrenceAgenda.linkCandidatesIfAvailable(for: occurrence, in: book)
        }

        var body: some View {
            NavigationStack {
                LumenForm {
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
                            Task { if await submission.retry(at: ledger.now()) { dismiss() } }
                        } discard: {
                            Task { if await submission.clear() == .saved { dismiss() } }
                        }
                    }
                }
                .lumenSheetTitle(title)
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

        private var title: String.LocalizationValue {
            switch level {
            case .postpone: "Postpone"
            case .record: occurrence.isDue ? (occurrence.isIncome ? "Record income" : "Record payment") : "Record early"
            case .link: "Link a record"
            case .change: occurrence.isIncome ? "Change this income" : "Change this payment"
            }
        }

        @ViewBuilder private var postpone: some View {
            Section {
                Button {
                    Task { await moveBy(days: 1) }
                } label: {
                    Text.shell("Tomorrow")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.occurrence.postpone.tomorrow")
                Button {
                    Task { await moveBy(days: 7) }
                } label: {
                    Text.shell("In a week")
                }
                .buttonStyle(.actionCapsule)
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
                .buttonStyle(.actionCapsule)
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
                        candidate.free.amount < occurrence.unlinked.amount ? candidate.free : occurrence.unlinked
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
                date = base.addingDaysIfInRange(1).flatMap(NativeFinancialDay.display) ?? ledger.now()
            case .record:
                amountText = hidden ? "" : LocalizedMoneyInput.text(occurrence.unlinked, locale: locale)
                date = ledger.instant(referenceDate)
            case .change:
                amountText = hidden ? "" : LocalizedMoneyInput.text(occurrence.amount, locale: locale)
                date = NativeFinancialDay.display(occurrence.dueDate) ?? ledger.now()
            case .link: break
            }
        }

        private func stamp() -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.now())
        }

        private func moveBy(days: Int) async {
            let base = max(today ?? occurrence.dueDate, occurrence.dueDate)
            guard let target = base.addingDaysIfInRange(days) else { return }
            await move(to: target)
        }

        private func moveToDate() async {
            guard let target = NativeFinancialDay.from(date) else { return }
            await move(to: target)
        }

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
            guard let read = ledger.financialRead else { invalid = true; return }
            let prepared: NativeOccurrencePrepared
            do {
                prepared = try NativeOccurrenceCommands.postpone(
                    occurrence, to: target, read: read, stamp: stamp())
            } catch {
                invalid = true
                return
            }
            invalid = false
            if await submission.submit(prepared, at: ledger.now()) { dismiss() }
        }

        private func save() async {
            guard await clearFailedCommand() else { return }
            guard let read = ledger.financialRead,
                let amount = LocalizedMoneyInput.money(
                    amountText, currency: occurrence.amount.currency, locale: locale)
            else { invalid = true; return }
            let command: NativeOccurrencePrepared
            do {
                command = try prepared(amount: amount, read: read)
            } catch {
                invalid = true
                return
            }
            invalid = false
            if await submission.submit(command, at: ledger.now()) { dismiss() }
        }

        private func prepared(amount: Money, read: FinancialEngineRead) throws -> NativeOccurrencePrepared {
            let day = NativeFinancialDay.from(date)
            switch level {
            case .record:
                guard let day else { throw NativeOccurrenceInputError.missing }
                return try NativeOccurrenceCommands.record(
                    occurrence, amount: amount, on: day, read: read, stamp: stamp())
            case .link:
                guard let chosenRecord else { throw NativeOccurrenceInputError.missing }
                return try NativeOccurrenceCommands.link(
                    occurrence, record: chosenRecord, amount: amount, read: read, stamp: stamp())
            case .change:
                guard let day else { throw NativeOccurrenceInputError.missing }
                return try NativeOccurrenceCommands.change(
                    occurrence, amount: amount, dueDate: day, read: read, stamp: stamp())
            case .postpone: throw NativeOccurrenceInputError.missing
            }
        }
    }
#endif
