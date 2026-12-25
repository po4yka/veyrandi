#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWeekendWindowPage: View {
        let windowID: UUID
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var editing = false
        @State private var retry: NativeLifeRetry?
        @Figures private var figures

        private func details(_ window: NativeWeekendWindow) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: NativeLifeFormat.range(window.dates, locale: locale))
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Dates")
                }
                .accessibilityElement(children: .combine)
                LabeledContent {
                    if let name = NativePurchaseCatalog.categoryName(window.category, in: ledger.book) {
                        Text(verbatim: NativeNameMask.name(name, hidden: hidden))
                    } else {
                        Text.shell("All categories")
                    }
                } label: {
                    Text.shell("Category to count")
                }
                .accessibilityElement(children: .combine)
                if let goal = NativeLifeGoals.name(window.goal, in: ledger.book) {
                    LabeledContent {
                        Text(verbatim: NativeNameMask.name(goal, hidden: hidden)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Goal")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.life.window.goal")
                }
                if let habit = life?.book?.habits.first(where: { $0.id == window.habit }) {
                    LabeledContent {
                        Text(verbatim: NativeNameMask.name(habit.name, hidden: hidden)).foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Habit")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.life.window.habit")
                }
            }
        }

        private var window: NativeWeekendWindow? { life?.book?.weekendWindows.first { $0.id == windowID } }

        var body: some View {
            LumenList {
                if let window {
                    details(window)
                    spendingSection(window)
                    actions(window)
                } else {
                    Text.shell("This record is no longer available.")
                }
            }
            .navigationTitle(Text(verbatim: NativeNameMask.name(window?.name ?? "", hidden: hidden)))
            .accessibilityIdentifier("native.life.window")
            .sheet(isPresented: $editing) {
                if let life, let window { NativeWeekendWindowForm(session: life, existing: window, now: ledger.now()) }
            }
            .nativeLifeWriteFailure($retry, session: life)
        }

        private func spendingSection(_ window: NativeWeekendWindow) -> some View {
            let spending = read(window)
            let times = times(window, spending)
            return Section {
                if window.budget != nil {
                    NativeLifeMoneyRow(
                        title: "Budget", value: window.budget, identifier: "native.life.window.budget",
                        time: times?.budget)
                }
                NativeLifeMoneyRow(
                    title: "Spent", value: spending?.recorded, missing: "Incomplete",
                    identifier: "native.life.window.spent", time: times?.recorded)
                if window.budget != nil {
                    NativeLifeMoneyRow(
                        title: "Left", value: spending?.remaining, missing: "Incomplete",
                        identifier: "native.life.window.remaining", time: times?.remaining)
                }
            } header: {
                Text.shell("Weekend window")
            } footer: {
                Text.shell("Recorded expenses between these dates, through today.")
            }
        }

        private func times(
            _ window: NativeWeekendWindow, _ spending: NativeWeekendSpending?
        ) -> (
            budget: (shown: String, spoken: String)?, recorded: (shown: String, spoken: String)?,
            remaining: (shown: String, spoken: String)?
        )? {
            guard figures.showsTime, let spending, let life = spending.life, life.expenseComplete else { return nil }
            let day = ledger.financialDay(referenceDate).map { min($0, window.dates.end) }
            guard
                let times = figures.block({ basis in
                    let spent = basis.flow(life.parts).expense.map { $0.isNegative ? ExactRational.zero : $0 }
                    let recorded = FigureEntry(
                        hours: spent, money: ExactRational(spending.recorded.amount), as: .cost, estimated: false)
                    guard let budget = window.budget else { return FigureBlock(entries: [recorded]) }
                    let limit = day.flatMap { basis.hours(budget, on: $0) }
                    return FigureBlock(entries: [
                        FigureEntry(hours: limit, money: ExactRational(budget.amount), as: .cost, estimated: false),
                        recorded,
                        FigureEntry(
                            hours: NativeLifeTime.difference(limit, spent),
                            money: spending.remaining.map { ExactRational($0.amount) }, as: .level, estimated: false),
                    ])
                })
            else { return nil }
            guard times.count == 3 else { return (nil, times[0].text, nil) }
            return (times[0].text, times[1].text, times[2].text)
        }

        private func read(_ window: NativeWeekendWindow) -> NativeWeekendSpending? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate),
                let unit = window.budget?.currency ?? currency?.value?.reportingCurrency
            else { return nil }
            return NativeWeekendSpending.readIfAvailable(
                window, read: read, today: today, currency: unit, rates: currency?.value?.activeRates ?? [])
        }

        private func actions(_ window: NativeWeekendWindow) -> some View {
            Section {
                if !window.archived, let today = ledger.financialDay(referenceDate), today <= window.dates.end {
                    NativeLifeActivityButton(
                        target: .init(kind: .weekend, id: windowID), identifier: "native.life.window.activity")
                }
                Button {
                    editing = true
                } label: {
                    Text.shell("Edit")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.life.window.edit").nativeWriteControl()
                Button {
                    Task { retry = await life?.write { book in try book.toggleArchive(windowID: window.id) } }
                } label: {
                    LumenWords(window.archived ? "Restore" : "Archive")
                }
                .buttonStyle(.actionCapsule)
                .disabled(life?.isSaving ?? true)
                .accessibilityIdentifier("native.life.window.archive").nativeWriteControl()
            }
        }
    }

    extension NativeLifeBook {
        mutating func toggleArchive(windowID: UUID) throws {
            guard let index = weekendWindows.firstIndex(where: { $0.id == windowID }) else {
                throw DomainValidationError.missingReference("weekend window")
            }
            weekendWindows[index].archived.toggle()
        }
    }

    struct NativeWeekendWindowForm: View {
        let session: NativeLifeSession
        let existing: NativeWeekendWindow?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var name = ""
        @State private var from: Date
        @State private var through: Date
        @State private var budget = ""
        @State private var currency: Currency?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var goal: EntityID<SavingsGoal>?
        @State private var habit: EntityID<HabitRule>?
        @State private var error: String.LocalizationValue?
        @State private var loaded = false

        init(session: NativeLifeSession, existing: NativeWeekendWindow?, now: Date) {
            self.session = session
            self.existing = existing
            _from = State(initialValue: now)
            _through = State(initialValue: now)
        }

        private func draftValues() -> [AnyHashable] {
            [
                name, from, through, budget, currency as AnyHashable, category as AnyHashable,
                goal as AnyHashable, habit as AnyHashable,
            ]
        }

        var body: some View {
            NativeLifeFormFrame(
                draft: draftValues, prepare: load,
                title: existing == nil ? "New weekend budget" : "Edit weekend budget", session: session,
                error: error, identifier: "native.life.window.save", save: save
            ) {
                TextField(text: $name) { Text.shell("Name").foregroundStyle(Lumen.secondaryInk) }
                    .accessibilityIdentifier("native.life.window.name")
                DatePicker(selection: $from, displayedComponents: .date) { Text.shell("Weekend from") }
                DatePicker(selection: $through, displayedComponents: .date) { Text.shell("Weekend through") }
                NativeLifeAmountField(
                    title: "Weekend budget \u{00B7} optional", text: $budget,
                    identifier: "native.life.window.budget.input")
                NativeLifeCurrencyPicker(currency: $currency, fallback: currencySession?.value?.reportingCurrency)
                NativeLifeCategoryPicker(
                    title: "Category to count \u{00B7} optional", none: "All categories", category: $category)
                NativeLifeGoalPicker(title: "Goal \u{00B7} optional", goal: $goal)
                    .accessibilityIdentifier("native.life.window.goal.input")
                NativeLifeHabitPicker(
                    title: "Habit \u{00B7} optional", habits: session.book?.habits ?? [], habit: $habit
                )
                .accessibilityIdentifier("native.life.window.habit.input")
            }
        }

        private func load() {
            guard !loaded else { return }
            loaded = true
            currency =
                NativeLifeFormat.currencies(ledger.book, fallback: currencySession?.value?.reportingCurrency).first
            if let existing {
                name = existing.name
                from = NativeFinancialDay.display(existing.dates.start) ?? from
                through = NativeFinancialDay.display(existing.dates.end) ?? through
                budget = existing.budget.map { NativeLifeFormat.input($0, locale: locale) } ?? ""
                currency = existing.budget?.currency ?? currency
                category = existing.category
                goal = existing.goal
                habit = existing.habit
            } else {
                let calendar = Calendar.current
                let today = ledger.instant(referenceDate)
                let saturday =
                    calendar.nextDate(
                        after: calendar.startOfDay(for: today).addingTimeInterval(-1),
                        matching: DateComponents(weekday: 7), matchingPolicy: .nextTime) ?? today
                from = saturday
                through = calendar.date(byAdding: .day, value: 1, to: saturday) ?? saturday
            }
        }

        private func save() async {
            guard let valid = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            guard let start = NativeFinancialDay.from(from), let end = NativeFinancialDay.from(through),
                let dates = FinancialDateRange.ifValid(start: start, end: end)
            else { error = "The date range is inconsistent."; return }
            var amount: Money?
            if NativeLifeFormat.optionalText(budget) != nil {
                guard let currency,
                    let parsed = LocalizedMoneyInput.money(budget, currency: currency, locale: locale),
                    !parsed.isNegative
                else { error = "Enter a valid amount."; return }
                amount = parsed
            }
            let saved = await session.update { book in
                if let existing, let index = book.weekendWindows.firstIndex(where: { $0.id == existing.id }) {
                    book.weekendWindows[index].name = valid
                    book.weekendWindows[index].dates = dates
                    book.weekendWindows[index].budget = amount
                    book.weekendWindows[index].category = category
                    book.weekendWindows[index].goal = goal
                    book.weekendWindows[index].habit = habit
                } else {
                    book.weekendWindows.append(
                        .init(
                            name: valid, dates: dates, budget: amount, category: category, goal: goal, habit: habit))
                }
            }
            if saved { dismiss() } else { error = "Could not save" }
        }
    }
#endif
