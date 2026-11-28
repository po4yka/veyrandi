#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeRepeatingPaymentSheet: View {
        let id: EntityID<RepeatingPayment>
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeOccurrenceSubmission?
        @State private var notPrepared = false
        @State private var isEditing = false
        @State private var level: Level?

        enum Level: Hashable, Identifiable {
            case pause, end
            var id: Self { self }
        }

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }
        private var row: NativeRepeatingPaymentRow? {
            guard let book = ledger.book, let today else { return nil }
            let rules = NativeRecordedRead.value("repeating payment rules") {
                try NativeOccurrenceAgenda.rules(in: book, asOf: today)
            }
            return rules?.first { $0.id == id }
        }

        var body: some View {
            NavigationStack {
                stackContent2
            }
            .interactiveDismissDisabled(submission?.pending != nil)
            .task { if submission == nil { submission = NativeOccurrenceSubmission(ledger: ledger) } }
        }

        @ViewBuilder private var stackContent2: some View {
            LumenList {
                if let row {
                    facts(row)
                    upcoming
                    actions(row)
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
            .accessibilityIdentifier("native.repeating.sheet")
            .navigationTitle(Text.shell(row?.isOnce == true ? "Planned payment" : "Repeating payment"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { if await submission?.abandon() != false { dismiss() } }
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.repeating.done")
                    .disabled(submission?.isSubmitting == true)
                }
            }
            .navigationDestination(for: FinancialDate.self) { slot in
                NativeOccurrenceSheet(plan: id, slot: slot)
            }
            .sheet(isPresented: $isEditing) { NativeRepeatingPaymentForm(original: id) }
            .sheet(item: $level) { level in
                if let submission {
                    NativeRepeatingPaymentDateSheet(
                        level: level, submission: submission, earliest: earliest
                    ) { first, last in
                        await change(level, first: first, last: last)
                    }
                }
            }

        }

        @ViewBuilder private func facts(_ row: NativeRepeatingPaymentRow) -> some View {
            Section {
                Text(verbatim: text.name(row.name)).font(.headline)
                if !row.isOnce {
                    Text(verbatim: text.state(row.state)).accessibilityIdentifier("native.repeating.state")
                }
                cell(
                    "Amount",
                    row.current.isEstimate ? text.estimate(row.current.amount) : text.money(row.current.amount))
                if !row.isOnce { cell("Repeats", text.schedule(row.current.recurrence.terms.settings.schedule)) }
                if let next = row.next { cell("Next payment", text.date(next.dueDate)) }
                if let account = accountLabel(row) { cell("Account", account) }
                if let note = row.current.note, !hidden { cell("Note", note) }
            }
        }

        @ViewBuilder private var upcoming: some View {
            if let rows = upcomingRows() {
                if !rows.isEmpty {
                    Section {
                        ForEach(rows) { occurrence in
                            NavigationLink(value: occurrence.slot) {
                                NativeOccurrenceRowLabel(occurrence: occurrence, text: text)
                            }
                            .accessibilityIdentifier("native.occurrence.row.\(occurrence.id)")
                        }
                    } header: {
                        Text.shell("Payments")
                    }
                }
            }
        }

        @ViewBuilder private func actions(_ row: NativeRepeatingPaymentRow) -> some View {
            Section {
                if !isEnded(row.state) {
                    Button {
                        isEditing = true
                    } label: {
                        Text.shell("Edit plan")
                    }
                    .accessibilityIdentifier("native.repeating.edit").nativeWriteControl()
                }
                if isPaused(row.state) {
                    Button {
                        Task { await resume() }
                    } label: {
                        Text.shell("Resume plan")
                    }
                    .accessibilityIdentifier("native.repeating.resume").nativeWriteControl()
                } else if !isEnded(row.state), !row.isOnce {
                    Button {
                        level = .pause
                    } label: {
                        Text.shell("Pause plan")
                    }
                    .accessibilityIdentifier("native.repeating.pause").nativeWriteControl()
                }
                if !isEnded(row.state), !row.isOnce {
                    Button(role: .destructive) {
                        level = .end
                    } label: {
                        Text.shell("End plan")
                    }
                    .accessibilityIdentifier("native.repeating.end").nativeWriteControl()
                }
            }
            .disabled(submission?.isSubmitting != false || submission?.pending != nil)
        }

        private func cell(_ title: LocalizedStringKey, _ value: String) -> some View {
            LabeledContent {
                Text(verbatim: value).foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell(title)
            }
        }

        private func isPaused(_ state: NativeRepeatingPaymentState) -> Bool {
            switch state {
            case .pausedSince, .paused, .pausesFrom: true
            default: false
            }
        }

        private func isEnded(_ state: NativeRepeatingPaymentState) -> Bool {
            if case .ended = state { return true }
            return false
        }

        private func stamp() -> NativeOccurrenceStamp {
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: Date())
        }

        private func resume() async {
            guard let read = ledger.financialRead, let today, let submission else { return }
            do {
                let prepared = try NativeOccurrenceCommands.resume(id, on: today, read: read, stamp: stamp())
                notPrepared = false
                await submission.submit(prepared, at: Date())
            } catch {
                NativeFailureLog.record("repeating payment resume", error)
                notPrepared = true
            }
        }

        private var earliest: FinancialDate? {
            ledger.book?.planning.repeatingPayments.first { $0.payment.id == id }?.terms
                .map(\.recurrence.terms.effective.start).min()
        }

        private func change(_ level: Level, first: FinancialDate, last: FinancialDate?) async -> Bool {
            guard let read = ledger.financialRead, let submission else { return false }
            let prepared: NativeOccurrencePrepared
            do {
                switch level {
                case .pause:
                    prepared = try NativeOccurrenceCommands.pause(
                        id, from: first, through: last, read: read, stamp: stamp())
                case .end:
                    prepared = try NativeOccurrenceCommands.end(id, after: first, read: read, stamp: stamp())
                }
            } catch {
                NativeFailureLog.record("repeating payment change", error)
                return false
            }
            return await submission.submit(prepared, at: Date())
        }
    }

    extension NativeRepeatingPaymentSheet {
        private func accountLabel(_ row: NativeRepeatingPaymentRow) -> String? {
            guard let book = ledger.book else { return nil }
            return NativeRecordedRead.value("repeating payment account label") {
                try NativeAccountUnitLabel.text(for: row.current.account, in: book, hidden: hidden, locale: locale)
            }
        }

        private func upcomingRows() -> [NativeOccurrence]? {
            guard let book = ledger.book, let today, let row else { return nil }
            return NativeRecordedRead.value("repeating payment upcoming") {
                let near = try today.adding(days: -31)
                let far = try today.adding(days: 92)
                let first = try today.adding(days: -400)
                let last = try today.adding(days: 800)
                guard let window = FinancialDateRange(checkedStart: first, end: last) else { return [] }
                return try NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today)
                    .filter { value in
                        guard value.plan == id else { return false }
                        return (value.dueDate >= near && value.dueDate <= far) || value.id == row.next?.id
                            || (value.isOpen && value.dueDate < today) || (value.isOpen && value.dueDate != value.slot)
                    }
            }
        }
    }

    private struct NativeRepeatingPaymentDateSheet: View {
        let level: NativeRepeatingPaymentSheet.Level
        let submission: NativeOccurrenceSubmission
        let earliest: FinancialDate?
        let apply: (FinancialDate, FinancialDate?) async -> Bool
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var first = Date()
        @State private var last = Date()
        @State private var untilDate = false
        @State private var invalid = false

        var body: some View {
            NavigationStack {
                stackContent
            }
            .task {
                let today = referenceDate ?? Date()
                let start = earliest.flatMap(NativeFinancialDay.display) ?? today
                first = max(today, start)
                last = first
            }
        }

        @ViewBuilder private var stackContent: some View {
            LumenForm {
                if let firstDay = NativeFinancialDay.from(first) {
                    NativeBudgetDatePicker(
                        title: level == .pause ? "Pause from" : "Last payment day", selection: $first, day: firstDay
                    )
                }
                if level == .pause {
                    Toggle(isOn: $untilDate) { Text.shell("Until a date") }
                        .accessibilityIdentifier("native.repeating.until")
                    if untilDate, let lastDay = NativeFinancialDay.from(last) {
                        NativeBudgetDatePicker(title: "Pause until", selection: $last, day: lastDay)
                    }
                }
                if invalid { Text.shell("Check the date.") }
                if let failure = submission.failure {
                    NativeOccurrenceFailure(failure: failure) {
                        Task { if await submission.retry(at: Date()) { dismiss() } }
                    } discard: {
                        Task { if await submission.clear() == .saved { dismiss() } }
                    }
                }
            }
            .interactiveDismissDisabled(submission.pending != nil)
            .navigationTitle(Text.shell(level == .pause ? "Pause plan" : "End plan"))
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
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .accessibilityIdentifier("native.repeating.level.save")
                }
            }

        }

        private func save() async {
            guard let firstDay = NativeFinancialDay.from(first) else { invalid = true; return }
            let lastDay = untilDate ? NativeFinancialDay.from(last) : nil
            switch await submission.clear() {
            case .saved: dismiss(); return
            case .blocked: return
            case .cleared: break
            }
            if await apply(firstDay, lastDay) { dismiss() } else { invalid = submission.failure == nil }
        }
    }

    struct NativeOccurrenceRowLabel: View {
        let occurrence: NativeOccurrence
        let text: NativeRepeatingPaymentText

        var body: some View {
            HStack {
                Image(systemName: text.symbol(occurrence.status)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text.date(occurrence.dueDate))
                    Text(verbatim: text.status(occurrence.status)).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
                Spacer()
                Text(verbatim: text.amount(occurrence))
            }
        }
    }

    struct NativeOccurrenceFailure: View {
        let failure: NativeLedgerSession.Failure
        let retry: () -> Void
        let discard: () -> Void

        var body: some View {
            Section {
                Text.shell(key).accessibilityIdentifier("native.occurrence.failure")
                if failure != .conflict {
                    Button(action: retry) { Text.shell("Retry") }
                        .accessibilityIdentifier("native.occurrence.retry")
                }
                if failure != .unknownOutcome {
                    Button(action: discard) { Text.shell("Discard changes") }
                        .accessibilityIdentifier("native.occurrence.discard")
                }
            }
        }

        private var key: LocalizedStringKey {
            switch failure {
            case .unknownOutcome: "The save outcome is unknown. Retry the original command or check its outcome."
            case .conflict: "This payment changed. Check it and try again."
            default: "Could not save. Your entries remain available."
            }
        }
    }
#endif
