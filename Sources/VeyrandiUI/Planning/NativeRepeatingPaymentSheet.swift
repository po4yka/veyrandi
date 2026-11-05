#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The rule sheet: what repeats, its state, the payments around today, and the changes to the whole rule.
    struct NativeRepeatingPaymentSheet: View {
        let id: EntityID<RepeatingPayment>
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var submission: NativeOccurrenceSubmission?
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
            return (try? NativeOccurrenceAgenda.rules(in: book, asOf: today))?.first { $0.id == id }
        }

        var body: some View {
            NavigationStack {
                List {
                    if let row {
                        facts(row)
                        upcoming
                        actions(row)
                    }
                    if let failure = submission?.failure {
                        NativeOccurrenceFailure(failure: failure) {
                            Task { await submission?.retry(at: Date()) }
                        }
                    }
                }
                .accessibilityIdentifier("native.repeating.sheet")
                .navigationTitle(Text.shell("Repeating payment"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { if await submission?.abandon() != false { dismiss() } }
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.repeating.done")
                    }
                }
                .navigationDestination(for: FinancialDate.self) { slot in
                    NativeOccurrenceSheet(plan: id, slot: slot)
                }
                .sheet(isPresented: $isEditing) { NativeRepeatingPaymentForm(original: id) }
                .sheet(item: $level) { level in
                    NativeRepeatingPaymentDateSheet(level: level) { first, last in
                        await change(level, first: first, last: last)
                    }
                }
            }
            .task { if submission == nil { submission = NativeOccurrenceSubmission(ledger: ledger) } }
        }

        @ViewBuilder private func facts(_ row: NativeRepeatingPaymentRow) -> some View {
            Section {
                Text(verbatim: text.name(row.name)).font(.headline)
                Text(verbatim: text.state(row.state)).accessibilityIdentifier("native.repeating.state")
                cell("Amount", row.current.isEstimate && !hidden
                    ? Localizer(locale: locale)("About \(text.money(row.current.amount))")
                    : text.money(row.current.amount))
                cell("Repeats", text.schedule(row.current.recurrence.terms.settings.schedule))
                if let next = row.next { cell("Next payment", text.date(next.dueDate)) }
                if let book = ledger.book,
                    let account = try? NativeAccountUnitLabel.text(
                        for: row.current.account, in: book, hidden: hidden, locale: locale)
                {
                    cell("Account", account)
                }
                if let note = row.current.note, !hidden { cell("Note", note) }
            }
        }

        /// A month back and three months ahead, so an overdue payment is here too.
        @ViewBuilder private var upcoming: some View {
            if let book = ledger.book, let today, let first = try? today.adding(days: -31),
                let last = try? today.adding(days: 92), let window = try? FinancialDateRange(start: first, end: last)
            {
                let rows = ((try? NativeOccurrenceAgenda.occurrences(in: book, window: window, asOf: today)) ?? [])
                    .filter { $0.plan == id }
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
                Button {
                    isEditing = true
                } label: {
                    Text.shell("Edit plan")
                }
                .accessibilityIdentifier("native.repeating.edit")
                if isPaused(row.state) {
                    Button {
                        Task { await resume() }
                    } label: {
                        Text.shell("Resume plan")
                    }
                    .accessibilityIdentifier("native.repeating.resume")
                } else if !isEnded(row.state) {
                    Button {
                        level = .pause
                    } label: {
                        Text.shell("Pause plan")
                    }
                    .accessibilityIdentifier("native.repeating.pause")
                }
                if !isEnded(row.state) {
                    Button(role: .destructive) {
                        level = .end
                    } label: {
                        Text.shell("End plan")
                    }
                    .accessibilityIdentifier("native.repeating.end")
                }
            }
            .disabled(submission?.isSubmitting != false || submission?.pending != nil)
        }

        private func cell(_ title: LocalizedStringKey, _ value: String) -> some View {
            LabeledContent {
                Text(verbatim: value)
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
            guard let read = ledger.financialRead, let today, let submission,
                let prepared = try? NativeOccurrenceCommands.resume(id, on: today, read: read, stamp: stamp())
            else { return }
            await submission.submit(prepared, at: Date())
        }

        private func change(_ level: Level, first: FinancialDate, last: FinancialDate?) async -> Bool {
            guard let read = ledger.financialRead, let submission else { return false }
            let prepared: NativeOccurrencePrepared?
            switch level {
            case .pause:
                prepared = try? NativeOccurrenceCommands.pause(id, from: first, through: last, read: read, stamp: stamp())
            case .end:
                prepared = try? NativeOccurrenceCommands.end(id, after: first, read: read, stamp: stamp())
            }
            guard let prepared else { return false }
            return await submission.submit(prepared, at: Date())
        }
    }

    /// Pause (until I resume, or until a date) and End (from a date).
    private struct NativeRepeatingPaymentDateSheet: View {
        let level: NativeRepeatingPaymentSheet.Level
        let apply: (FinancialDate, FinancialDate?) async -> Bool
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var first = Date()
        @State private var last = Date()
        @State private var untilDate = false
        @State private var invalid = false

        var body: some View {
            NavigationStack {
                Form {
                    if let firstDay = NativeFinancialDay.from(first) {
                        NativeBudgetDatePicker(
                            title: level == .pause ? "Pause from" : "Last payment day", selection: $first, day: firstDay)
                    }
                    if level == .pause {
                        Toggle(isOn: $untilDate) { Text.shell("Until a date") }
                            .accessibilityIdentifier("native.repeating.until")
                        if untilDate, let lastDay = NativeFinancialDay.from(last) {
                            NativeBudgetDatePicker(title: "Pause until", selection: $last, day: lastDay)
                        }
                    }
                    if invalid { Text.shell("Check the name, the amount and the dates.") }
                }
                .navigationTitle(Text.shell(level == .pause ? "Pause plan" : "End plan"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button { dismiss() } label: { Text.shell("Cancel") }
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
            .task {
                first = referenceDate ?? Date()
                last = first
            }
        }

        private func save() async {
            guard let firstDay = NativeFinancialDay.from(first) else { invalid = true; return }
            let lastDay = untilDate ? NativeFinancialDay.from(last) : nil
            if await apply(firstDay, lastDay) { dismiss() } else { invalid = true }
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
                    Text(verbatim: text.status(occurrence.status)).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Text(verbatim: text.amount(occurrence))
            }
        }
    }

    /// `Could not save` with Retry. An unknown outcome also keeps the sheet open until the user checks it.
    struct NativeOccurrenceFailure: View {
        let failure: NativeLedgerSession.Failure
        let retry: () -> Void

        var body: some View {
            Section {
                Text.shell(key).accessibilityIdentifier("native.occurrence.failure")
                if failure != .conflict {
                    Button(action: retry) { Text.shell("Retry") }
                        .accessibilityIdentifier("native.occurrence.retry")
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
