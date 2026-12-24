#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeToolRow<Drawing: NativeLifeToolDrawing>: View {
        let id: UUID
        let name: String
        let archived: Bool
        let state: FigureWords?
        let drawing: Drawing?
        let memory: NativeLifeToolMemory
        var moves = true
        @State private var onScreen = false
        @Environment(\.locale) private var locale
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.lumenCover) private var cover
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.nativeLifeToolsPlaying) private var playing

        private var seen: Bool {
            playing && onScreen && scenePhase == .active && cover?.isCovered != true && lock?.shouldCover != true
        }

        private var words: FigureWords? {
            guard archived else { return state }
            let archived = Localizer(locale: locale)("Archived")
            return FigureWords(
                shown: [archived, state?.shown].compactMap(\.self).joined(separator: " \u{00B7} "),
                spoken: [archived, state?.spoken].compactMap(\.self).joined(separator: ", "))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(verbatim: name).lineLimit(1)
                        Spacer(minLength: 0)
                        note.lineLimit(1)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        LumenWords(verbatim: name)
                        note
                    }
                }
                NativeLifeToolMark(
                    id: id, drawing: drawing, memory: memory, playing: seen, moves: moves && !archived
                )
                .opacity(archived ? 0.5 : 1)
                .onScrollVisibilityChange(threshold: 0.6) { onScreen = $0 }
            }
            .padding(.vertical, 4)
        }

        @ViewBuilder private var note: some View {
            if let words {
                Text(verbatim: words.shown).font(Font.allo(.subheadline)).monospacedDigit()
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityLabel(Text(verbatim: words.spoken))
            }
        }
    }

    extension EnvironmentValues {
        @Entry var nativeLifeToolsPlaying = false
    }

    struct NativeShoppingToolRow: View {
        let list: NativeShoppingList
        let memory: NativeLifeToolMemory
        @Environment(\.locale) private var locale

        var body: some View {
            NativeLifeToolRow(
                id: list.id, name: list.name, archived: list.archived, state: state, drawing: NativeSheafDrawing(list),
                memory: memory)
        }

        private var state: FigureWords? {
            guard !list.items.isEmpty else { return nil }
            let text = Localizer(locale: locale)
            let taken = list.items.count(where: \.inBasket).formatted(.number.locale(locale))
            let shown = text("\(taken) of \(list.items.count.formatted(.number.locale(locale)))")
            return FigureWords(shown: shown, spoken: text("In basket") + ", " + shown)
        }
    }

    struct NativeWeekendToolRow: View {
        let window: NativeWeekendWindow
        let today: FinancialDate?
        let memory: NativeLifeToolMemory
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            let spending = hidden ? nil : read()
            NativeLifeToolRow(
                id: window.id, name: NativeNameMask.name(window.name, hidden: hidden), archived: window.archived,
                state: state(spending),
                drawing: drawing(spending), memory: memory, moves: !hidden)
        }

        private func read() -> NativeWeekendSpending? {
            guard let read = ledger.financialRead, let today,
                let unit = window.budget?.currency ?? currency?.value?.reportingCurrency
            else { return nil }
            return NativeWeekendSpending.readIfAvailable(
                window, read: read, today: today, currency: unit, rates: currency?.value?.activeRates ?? [])
        }

        private func drawing(_ spending: NativeWeekendSpending?) -> NativeArchDrawing? {
            guard let today, hidden || ledger.financialRead != nil else { return nil }
            return NativeArchDrawing(
                window.dates, today: today, budget: window.budget, remaining: spending?.remaining)
        }

        private func state(_ spending: NativeWeekendSpending?) -> FigureWords? {
            let text = Localizer(locale: locale)
            if hidden {
                let dates = NativeLifeFormat.range(window.dates)
                return FigureWords(shown: dates, spoken: dates + ", " + text("Amounts are hidden"))
            }
            guard ledger.financialRead != nil else { return nil }
            guard let spending else {
                return FigureWords(shown: text("Incomplete"), spoken: text("Incomplete"))
            }
            guard let remaining = spending.remaining else {
                let figure = figure(spending.recorded, spending)
                return FigureWords(
                    shown: text("Spent") + " \u{00B7} " + figure.shown, spoken: text("Spent") + ", " + figure.spoken)
            }
            guard remaining.amount.isNegative else {
                let figure = figure(remaining, spending)
                return FigureWords(shown: text("\(figure.shown) left"), spoken: text("\(figure.spoken) left"))
            }
            let figure = figure(remaining.negated(), spending)
            return FigureWords(
                shown: text("\(figure.shown) over the budget"), spoken: text("\(figure.spoken) over the budget"))
        }

        private func figure(_ money: Money, _ spending: NativeWeekendSpending) -> FigureWords {
            let text = Localizer(locale: locale)
            let time = figures.block { basis in
                guard let life = spending.life, life.expenseComplete, let today else { return nil }
                let spent = basis.flow(life.parts).expense.map { $0.isNegative ? ExactRational.zero : $0 }
                var hours = spent
                if let budget = window.budget {
                    let limit = basis.hours(budget, on: min(today, window.dates.end))
                    let over = spending.remaining?.amount.isNegative == true
                    hours = NativeLifeTime.difference(over ? spent : limit, over ? limit : spent)
                }
                guard hours?.isNegative == false else { return nil }
                return FigureBlock(entries: [
                    FigureEntry(hours: hours, money: ExactRational(money.amount), as: .cost, estimated: false)
                ])
            }
            return time?.first.map { FigureWords(shown: $0.shown, spoken: $0.spoken) }
                ?? FigureWords(shown: text.money(money), spoken: text.spokenMoney(money))
        }
    }

    struct NativeJobToolRow: View {
        let job: NativeJob
        let today: FinancialDate?
        let memory: NativeLifeToolMemory
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.calendar) private var calendar

        var body: some View {
            NativeLifeToolRow(
                id: job.id.rawValue, name: job.name, archived: job.archived, state: state,
                drawing: today.map { NativeRosterDrawing(job, today: $0, calendar: calendar) }, memory: memory)
        }

        private var state: FigureWords? {
            guard let today, let read = ledger.financialRead,
                let hours = NativeRosterDrawing.hours(job, read: read, today: today)
            else { return nil }
            let text = Localizer(locale: locale)
            let period = text("Last 7 days")
            let number = NativeLifeFormat.hours(hours, locale: locale)
            return FigureWords(
                shown: period + " \u{00B7} " + text("\(number) h"), spoken: period + ", " + text("\(number) hours"))
        }
    }

    struct NativeHabitToolRow: View {
        let habit: NativeHabit
        let today: FinancialDate?
        let memory: NativeLifeToolMemory
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale

        var body: some View {
            let summary = today.flatMap { today in
                ledger.financialRead.flatMap {
                    NativeHabitRecords.summaryIfAvailable(habit, read: $0, cutoff: today)
                }
            }
            NativeLifeToolRow(
                id: habit.id.rawValue, name: habit.name, archived: habit.archived, state: summary.map(state),
                drawing: summary.map { NativeLoopDrawing(habit, days: $0.slots) }, memory: memory)
        }

        private func state(_ summary: NativeHabitRecords.Summary) -> FigureWords {
            let title = Localizer(locale: locale)("Current streak")
            let count = summary.currentStreak.formatted(.number.locale(locale))
            return FigureWords(shown: title + " \u{00B7} " + count, spoken: title + ", " + count)
        }
    }

    struct NativeOwnedToolRow: View {
        let item: NativeOwnedItem
        let today: FinancialDate?
        let memory: NativeLifeToolMemory
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Figures private var figures

        var body: some View {
            let age = age
            NativeLifeToolRow(
                id: item.id.rawValue, name: item.name, archived: item.archived, state: state(age),
                drawing: known ? age.map { NativeRingsDrawing($0) } ?? .blank : nil, memory: memory)
        }

        private var known: Bool { today != nil && ledger.book != nil }

        private var age: NativeOwnedAge? {
            guard let today, let book = ledger.book else { return nil }
            return NativeOwnedAge(of: item, in: book, today: today)
        }

        private var workTime: FigureWords? {
            guard !hidden, let today, let lifeTime, let book = ledger.book,
                let time = NativeOwnedItemTime.makeIfAvailable(item, ledger: book, today: today, lifeTime: lifeTime),
                let day = figures.workTime(ofDay: time.days, time)
            else { return nil }
            let text = Localizer(locale: locale)
            return FigureWords(shown: text("\(day.shown) a day"), spoken: text("\(day.spoken) a day"))
        }

        private func state(_ age: NativeOwnedAge?) -> FigureWords? {
            let words = [age.map(ownership), workTime].compactMap(\.self)
            guard !words.isEmpty else { return nil }
            return FigureWords(
                shown: words.map(\.shown).joined(separator: " \u{00B7} "),
                spoken: words.map(\.spoken).joined(separator: ", "))
        }

        private func ownership(_ age: NativeOwnedAge) -> FigureWords {
            let text = Localizer(locale: locale)
            if let today, let last = item.lastDay, last <= today {
                let whole = text("It was with you for \(age.days + 1) days")
                return FigureWords(shown: whole, spoken: whole)
            }
            let years = age.months / 12
            let months = age.months % 12
            var parts: [String] = []
            if years > 0 { parts.append(text("\(years) years")) }
            if months > 0 { parts.append(text("\(months) months")) }
            if parts.isEmpty { parts.append(text("\(age.days) days")) }
            let title = text("Acquired")
            let time = parts.joined(separator: " ")
            return FigureWords(shown: title + " \u{00B7} " + time, spoken: title + ", " + time)
        }
    }
#endif
