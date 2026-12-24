#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeHabitFrequency: String, CaseIterable, Identifiable {
        case daily, weekly, monthly
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .daily: "Daily"
            case .weekly: "Weekly"
            case .monthly: "Monthly"
            }
        }
    }

    struct NativeHabitForm: View {
        @Environment(NativeLedgerSession.self) private var ledger
        let session: NativeLifeSession
        let existing: NativeHabit?
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var frequency = NativeHabitFrequency.daily
        @State private var weekdays: Set<Int> = [1]
        @State private var monthDay = 1
        @State private var starts: Date
        @State private var hasEnd = false
        @State private var ends: Date
        @State private var baseline = ""
        @State private var currency: Currency?
        @State private var error: String.LocalizationValue?

        init(session: NativeLifeSession, existing: NativeHabit?, now: Date) {
            self.session = session
            self.existing = existing
            _starts = State(initialValue: now)
            _ends = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [name, frequency, weekdays, monthDay, starts, hasEnd, ends, baseline, currency as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: existing == nil ? "New habit" : "Edit habit", session: session, error: error,
                identifier: "native.life.habit.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Habit name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.habit.name")
                LumenPicker(selection: $frequency) {
                    ForEach(NativeHabitFrequency.allCases) { Text.shell($0.title).tag($0) }
                } label: {
                    Text.shell("Repeats")
                }
                .accessibilityIdentifier("native.life.habit.frequency")
                if frequency == .weekly { weekdayToggles }
                if frequency == .monthly {
                    Stepper(value: $monthDay, in: 1...31) {
                        Text.shell("Day of the month: \(monthDay)")
                    }
                }
                DatePicker(selection: $starts, displayedComponents: .date) { Text.shell("Starts") }
                    .accessibilityIdentifier("native.life.habit.starts")
                Toggle(isOn: $hasEnd) { Text.shell("Has an end date") }
                if hasEnd {
                    DatePicker(selection: $ends, displayedComponents: .date) { Text.shell("Ends") }
                }
                if existing == nil {
                    NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                }
                NativeLifeAmountField(title: "Usual cost", text: $baseline, identifier: "native.life.habit.baseline")
            }
        }

        private var weekdayToggles: some View {
            let symbols = Calendar.current.standaloneWeekdaySymbols
            return ForEach(1...7, id: \.self) { day in
                Toggle(
                    isOn: Binding(
                        get: { weekdays.contains(day) },
                        set: { isOn in
                            if isOn { weekdays.insert(day) } else { weekdays.remove(day) }
                        })
                ) {
                    Text(verbatim: symbols[day % 7])
                }
            }
        }

        private func fill() {
            guard let existing else {
                currency =
                    NativeLifeFormat.currencies(ledger.book, fallback: currencySession?.value?.reportingCurrency).first
                starts = ledger.financialDay(referenceDate).flatMap(NativeFinancialDay.display) ?? starts
                ends = starts
                return
            }
            name = existing.name
            starts = NativeFinancialDay.display(existing.starts) ?? starts
            hasEnd = existing.ends != nil
            ends = existing.ends.flatMap(NativeFinancialDay.display) ?? starts
            switch existing.schedule {
            case .weekly(_, let days): frequency = .weekly; weekdays = days
            case .monthly(_, let day): frequency = .monthly; monthDay = day
            default: frequency = .daily
            }
            if !hidden, let money = existing.baseline { baseline = NativeLifeFormat.input(money, locale: locale) }
        }

        private var schedule: RecurrenceSchedule {
            switch frequency {
            case .daily: .daily(every: 1)
            case .weekly: .weekly(every: 1, weekdays: weekdays)
            case .monthly: .monthly(every: 1, day: monthDay)
            }
        }

        private func baselineMoney(currency: Currency) -> Money?? {
            guard !baseline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return .some(hidden ? existing?.baseline : nil)
            }
            guard let parsed = LocalizedMoneyInput.money(baseline, currency: currency, locale: locale),
                !parsed.isNegative
            else { return nil }
            return .some(parsed)
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            guard frequency != .weekly || !weekdays.isEmpty else {
                error = "Choose at least one day."
                return
            }
            guard let chosen = existing?.currency ?? currency, let first = NativeFinancialDay.from(starts) else {
                error = "Could not save"
                return
            }
            let last = hasEnd ? NativeFinancialDay.from(ends) : nil
            guard last.map({ $0 >= first }) ?? true else {
                error = "The end must be after the start."
                return
            }
            guard let money = baselineMoney(currency: chosen) else {
                error = "Enter an amount."
                return
            }
            let saved = await session.update { book in
                if let existing, let index = book.habits.firstIndex(where: { $0.id == existing.id }) {
                    book.habits[index].name = valid
                    book.habits[index].schedule = schedule
                    book.habits[index].starts = first
                    book.habits[index].ends = last
                    book.habits[index].baseline = money
                } else {
                    book.habits.append(
                        .init(
                            name: valid, schedule: schedule, starts: first, ends: last, currency: chosen,
                            baseline: money, createdAt: ledger.now()))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }

    struct NativeHabitPauseForm: View {
        let session: NativeLifeSession
        let habit: NativeHabit
        @Environment(\.dismiss) private var dismiss
        @State private var from: Date
        @State private var through: Date
        @State private var error: String.LocalizationValue?

        init(session: NativeLifeSession, habit: NativeHabit, now: Date) {
            self.session = session
            self.habit = habit
            _from = State(initialValue: now)
            _through = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [from, through]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues,
                title: "Add pause", session: session, error: error, identifier: "native.life.pause.save", save: save
            ) {
                DatePicker(selection: $from, displayedComponents: .date) { Text.shell("Starts") }
                DatePicker(selection: $through, displayedComponents: .date) { Text.shell("Ends") }
            }
        }

        private func save() async {
            guard let start = NativeFinancialDay.from(from), let end = NativeFinancialDay.from(through),
                let range = FinancialDateRange.ifValid(start: start, end: end)
            else {
                error = "The end must be after the start."
                return
            }
            let saved = await session.update { book in
                guard let index = book.habits.firstIndex(where: { $0.id == habit.id }) else {
                    throw DomainValidationError.missingReference("habit")
                }
                book.habits[index].pauses.append(range)
            }
            if saved {
                dismiss()
            } else {
                error = session.failure == nil ? "This pause is outside the habit dates." : "Could not save"
            }
        }
    }

    struct NativeHabitOutcomeForm: View {
        enum Choice: String, CaseIterable, Identifiable {
            case unknown, avoided, consumed
            var id: String { rawValue }
            var title: String.LocalizationValue {
                switch self {
                case .unknown: "Not recorded"
                case .avoided: "Avoided"
                case .consumed: "Consumed"
                }
            }
        }

        let session: NativeLifeSession
        let habit: NativeHabit
        let slot: FinancialDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var choice = Choice.unknown
        @State private var estimate = ""
        @State private var actual: EntityID<LedgerEvent>?
        @State private var error: String.LocalizationValue?

        private var sources: [NativeSourceRecords.Source] {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return [] }
            return NativeHabitRecords.actualSources(for: habit, slot: slot, in: book, today: today)
        }

        private func draftValues() -> [AnyHashable] {
            [choice, estimate, actual as AnyHashable]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: fill,
                title: "Result", session: session, error: error, identifier: "native.life.outcome.save", save: save
            ) {
                Text(verbatim: NativePlanText.day(slot, locale: locale))
                Picker(selection: $choice) {
                    ForEach(Choice.allCases) { LumenWords($0.title).tag($0) }
                } label: {
                    Text.shell("Result")
                }
                .lumenSegmentedPicker()
                .accessibilityIdentifier("native.life.outcome.choice")
                if choice == .avoided {
                    NativeLifeAmountField(
                        title: "Estimate for this time", text: $estimate, identifier: "native.life.outcome.estimate")
                }
                if choice == .consumed {
                    LumenPicker(selection: $actual) {
                        Text.shell("None").tag(EntityID<LedgerEvent>?.none)
                        ForEach(sources) { source in
                            Text(
                                verbatim: NativeWorkText.source(
                                    .init(event: source.event.id, component: source.component.id), book: ledger.book,
                                    hidden: hidden, locale: locale)
                            ).tag(Optional(source.event.id))
                        }
                    } label: {
                        Text.shell("Linked expense")
                    }
                }
            }
        }

        private func fill() {
            switch habit.outcome(on: slot) {
            case nil: choice = .unknown
            case .avoided(let money):
                choice = .avoided
                if !hidden, let money { estimate = NativeLifeFormat.input(money, locale: locale) }
            case .consumed(let event):
                choice = .consumed
                actual = event
            }
        }

        private func save() async {
            let outcome: NativeHabitOutcome?
            switch choice {
            case .unknown: outcome = nil
            case .consumed: outcome = .consumed(actual: actual)
            case .avoided:
                if estimate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if hidden, case .avoided(let kept)? = habit.outcome(on: slot) {
                        outcome = .avoided(estimate: kept)
                    } else {
                        outcome = .avoided(estimate: nil)
                    }
                } else {
                    guard
                        let parsed = LocalizedMoneyInput.money(
                            estimate, currency: habit.currency, locale: locale), !parsed.isNegative
                    else {
                        error = "Enter an amount."
                        return
                    }
                    outcome = .avoided(estimate: parsed)
                }
            }
            let saved = await session.update { try $0.setOutcome(outcome, slot: slot, habitID: habit.id) }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }
#endif
