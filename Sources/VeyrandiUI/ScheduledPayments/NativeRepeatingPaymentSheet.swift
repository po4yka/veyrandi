#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
        @State private var held = false

        enum Level: Hashable, Identifiable {
            case pause, end
            var id: Self { self }
        }

        @Figures private var figures
        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var text: NativeRepeatingPaymentText {
            .init(locale: locale, hidden: hidden, figures: figures, today: today)
        }
        private var row: NativeRepeatingPaymentRow? {
            guard let book = ledger.book, let today else { return nil }
            return NativeOccurrenceAgenda.rulesIfAvailable(in: book, asOf: today).first { $0.id == id }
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
                        Task { await submission?.retry(at: ledger.now()) }
                    } discard: {
                        Task { await submission?.clear() }
                    }
                }
            }
            .accessibilityIdentifier("native.repeating.sheet")
            .lumenSheetTitle(title)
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
            .onChange(of: isEditing || level != nil) { if $1 { held = true } }
            .sheet(isPresented: $isEditing, onDismiss: release) { NativeRepeatingPaymentForm(original: id) }
            .sheet(item: $level, onDismiss: release) { level in
                if let submission {
                    NativeRepeatingPaymentDateSheet(
                        level: level, submission: submission, earliest: earliest, now: ledger.now()
                    ) { first, last in
                        await change(level, first: first, last: last)
                    }
                }
            }

        }

        private func release() { held = false }

        @ViewBuilder private func facts(_ row: NativeRepeatingPaymentRow) -> some View {
            Section {
                NativeRepeatingPaymentLead(row: row, text: text, today: today, held: held)
            }
            Section {
                if let next = row.next { cell(row.isIncome ? "Next income" : "Next payment", text.date(next.dueDate)) }
                if let book = ledger.book,
                    let account = NativeAccountUnitLabel.textIfInBook(
                        for: row.current.account, in: book, hidden: hidden, locale: locale)
                {
                    cell("Account", account)
                }
                if let note = row.current.note, !hidden { cell("Note", note) }
            }
        }

        @ViewBuilder private var upcoming: some View {
            if let book = ledger.book, let today, let row {
                let rows = NativeOccurrenceAgenda.upcomingIfAvailable(of: row, in: book, asOf: today)
                if !rows.isEmpty {
                    Section {
                        ForEach(rows) { occurrence in
                            NavigationLink(value: occurrence.slot) {
                                NativeOccurrenceRowLabel(occurrence: occurrence, text: text)
                            }
                            .accessibilityIdentifier("native.occurrence.row.\(occurrence.id)")
                        }
                    } header: {
                        Text.shell(row.isIncome ? "Income" : "Payments")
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
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.repeating.edit").nativeWriteControl()
                }
                if isPaused(row.state) {
                    Button {
                        Task { await resume() }
                    } label: {
                        Text.shell("Resume plan")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.repeating.resume").nativeWriteControl()
                } else if !isEnded(row.state), !row.isOnce {
                    Button {
                        level = .pause
                    } label: {
                        Text.shell("Pause plan")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.repeating.pause").nativeWriteControl()
                }
                if !isEnded(row.state), !row.isOnce {
                    Button(role: .destructive) {
                        level = .end
                    } label: {
                        Text.shell("End plan")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.repeating.end").nativeWriteControl()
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
            .init(operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.now())
        }

        private func resume() async {
            guard let read = ledger.financialRead, let today, let submission else { return }
            let prepared: NativeOccurrencePrepared
            do {
                prepared = try NativeOccurrenceCommands.resume(id, on: today, read: read, stamp: stamp())
            } catch {
                notPrepared = true
                return
            }
            notPrepared = false
            await submission.submit(prepared, at: ledger.now())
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
                return false
            }
            return await submission.submit(prepared, at: ledger.now())
        }
    }

    extension NativeRepeatingPaymentSheet {
        private var title: String.LocalizationValue {
            let once = row?.isOnce == true
            if row?.isIncome == true { return once ? "Planned income" : "Repeating income" }
            return once ? "Planned payment" : "Repeating payment"
        }
    }

    private struct NativeRepeatingPaymentDateSheet: View {
        let level: NativeRepeatingPaymentSheet.Level
        let submission: NativeOccurrenceSubmission
        let earliest: FinancialDate?
        let apply: (FinancialDate, FinancialDate?) async -> Bool
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var first: Date
        @State private var last: Date
        @State private var untilDate = false
        @State private var invalid = false

        init(
            level: NativeRepeatingPaymentSheet.Level, submission: NativeOccurrenceSubmission, earliest: FinancialDate?,
            now: Date, apply: @escaping (FinancialDate, FinancialDate?) async -> Bool
        ) {
            self.level = level; self.submission = submission; self.earliest = earliest; self.apply = apply
            _first = State(initialValue: now); _last = State(initialValue: now)
        }

        var body: some View {
            NavigationStack {
                stackContent
            }
            .task {
                let today = ledger.instant(referenceDate)
                let start = earliest.flatMap(NativeFinancialDay.display) ?? today
                first = max(today, start)
                last = first
            }
        }

        @ViewBuilder private var stackContent: some View {
            LumenForm {
                if let firstDay = NativeFinancialDay.from(first) {
                    NativeBudgetDatePicker(
                        title: level == .pause ? "Pause from" : "Last day", selection: $first, day: firstDay
                    )
                    NativeScheduleWeek(selection: $first, earliest: earliest)
                }
                if level == .pause {
                    Toggle(isOn: $untilDate) { Text.shell("Until a date") }
                        .accessibilityIdentifier("native.repeating.until")
                    if untilDate, let lastDay = NativeFinancialDay.from(last) {
                        NativeBudgetDatePicker(title: "Pause until", selection: $last, day: lastDay)
                        NativeScheduleWeek(selection: $last, earliest: NativeFinancialDay.from(first))
                    }
                }
                if invalid { Text.shell("Check the date.") }
                if let failure = submission.failure {
                    NativeOccurrenceFailure(failure: failure) {
                        Task { if await submission.retry(at: ledger.now()) { dismiss() } }
                    } discard: {
                        Task { if await submission.clear() == .saved { dismiss() } }
                    }
                }
            }
            .interactiveDismissDisabled(submission.pending != nil)
            .lumenSheetTitle(level == .pause ? "Pause plan" : "End plan")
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
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let isLarge = textSize.isAccessibilitySize
            let layout =
                isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
            layout {
                if !isLarge { Image(systemName: text.symbol(occurrence.status)).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text.date(occurrence.dueDate))
                    Text(verbatim: text.status(occurrence.status, income: occurrence.isIncome)).font(
                        Font.allo(.footnote)
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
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
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.occurrence.retry")
                }
                if failure != .unknownOutcome {
                    Button(action: discard) { Text.shell("Discard changes") }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.occurrence.discard")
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
