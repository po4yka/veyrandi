#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @MainActor struct NativeLifeTimeStructureTests {
        private let english = Locale(identifier: "en_US")

        private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }
        private func september(_ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: day) }
        private func euros(_ value: String) throws -> ExactQuantity {
            ExactQuantity(value: try hours(value), unit: .money(.eur))
        }

        private func figures(_ lifeTime: NativeLifeTime) -> FigureRenderer {
            FigureRenderer(selected: true, lifeTime: lifeTime, hidden: false, locale: english)
        }

        private func flat() throws -> NativeLifeTime {
            try #require(NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: nil))
        }

        private func pay(_ first: String, then second: String, from change: FinancialDate) throws -> NativeLifeTime {
            let low = try PayDefinition(basis: .hourly(Money(first, currency: .eur)), adjustments: PayAdjustments())
            let high = try PayDefinition(basis: .hourly(Money(second, currency: .eur)), adjustments: PayAdjustments())
            let job = NativeJob(
                name: "Cafe", currency: .eur,
                terms: [
                    NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                    NativeJobTerms(starts: change, definition: high),
                ], createdAt: Date(timeIntervalSince1970: 1_790_208_000))
            return try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        }

        private func part(
            _ kind: NativeLifeTimePart.Kind, _ amount: String, day: Int,
            category: EntityID<VeyrandiCore.Category>? = nil
        ) throws -> NativeLifeTimePart {
            .init(kind: kind, amount: try hours(amount), currency: .eur, date: try september(day), category: category)
        }

        private func report(_ parts: [NativeLifeTimePart]) -> NativeLifeTimeReportParts {
            NativeLifeTimeReportParts(parts: parts, incomeComplete: true, expenseComplete: true)
        }

        private func item(_ amount: String, estimate: Bool) throws -> NativePlannedItem {
            NativePlannedItem(
                source: .subscription(EntityID<Subscription>()), name: "Plan", date: try september(26),
                amount: try Money(amount, currency: .eur), isEstimate: estimate, status: nil)
        }

        @Test("A planned day total and the month totals mark an estimate when one of their items is one")
        func plannedEstimates() throws {
            let text = NativePlannedText(
                locale: english, hidden: false, figures: figures(try flat()), today: try september(26))
            let marked = try NativePlannedDay(
                date: try september(26), items: [try item("20", estimate: true), try item("40", estimate: false)])
            #expect(text.total(marked) == "\u{2248}\u{00A0}3 h")
            #expect(text.total(marked, sum: .hours(try hours("3"))) == "\u{2248}\u{00A0}3 h")
            let exact = try NativePlannedDay(date: try september(26), items: [try item("60", estimate: false)])
            #expect(text.total(exact) == "3 h")
            #expect(text.total(exact, sum: .hours(try hours("3"))) == "3 h")
        }

        private func envelope(_ remaining: String, estimated: Bool = false) throws -> NativeBudgetEnvelopeFigures {
            let limit = try Money("400", currency: .eur)
            return NativeBudgetEnvelopeFigures(
                ruleID: EntityID<BudgetRule>(), categoryID: EntityID<VeyrandiCore.Category>(), name: "Food",
                limit: limit, capacity: limit, spent: nil, remaining: try Money(remaining, currency: .eur),
                available: nil, isOver: remaining.hasPrefix("-"), exactRemaining: try euros(remaining),
                isEstimated: estimated)
        }

        private func budgetTime(spent: String, day: Int, in time: NativeLifeTime) throws -> NativeBudgetTime {
            try #require(
                NativeBudgetTime(
                    limit: try hours("400"), currency: .eur, days: [try september(day)],
                    parts: [try part(.expense, spent, day: day)], basis: try september(24), in: time))
        }

        @Test("An envelope row marks its estimate in time as it does in money")
        func envelopeEstimate() throws {
            let time = try flat()
            let rows = [try envelope("-50", estimated: true), try envelope("100")]
            let hours = [
                rows[0].ruleID: try budgetTime(spent: "450", day: 5, in: time),
                rows[1].ruleID: try budgetTime(spent: "300", day: 5, in: time),
            ]
            let shown = try #require(
                figures(time).block { _ in NativeBudgetEnvelopeFiguresSection.block(rows, times: hours) })
            #expect(shown.map(\.shown) == ["\u{2248}\u{00A0}2.5 h", "5 h"])
        }

        @Test("The most over envelope is the one most over in time, and money order breaks a tie")
        func mostOverInTime() throws {
            let time = try pay("10", then: "40", from: september(10))
            let early = try envelope("-100")
            let late = try envelope("-200")
            let hours = [
                early.ruleID: try budgetTime(spent: "500", day: 5, in: time),
                late.ruleID: try budgetTime(spent: "600", day: 20, in: time),
            ]
            let times = try #require(
                figures(time).block { _ in NativeBudgetEnvelopeFiguresSection.block([early, late], times: hours) })
            let shown = Dictionary(uniqueKeysWithValues: zip([early.ruleID, late.ruleID], times))
            #expect(NativeBudgetEnvelopeFiguresSection.mostOver([early, late], times: shown) == early)
            #expect(NativeBudgetEnvelopeFiguresSection.mostOver([early, late], times: [:]) == late)
            let even = [
                early.ruleID: try budgetTime(spent: "500", day: 20, in: try flat()),
                late.ruleID: try budgetTime(spent: "500", day: 20, in: try flat()),
            ]
            let tied = try #require(
                figures(try flat()).block { _ in NativeBudgetEnvelopeFiguresSection.block([early, late], times: even) })
            let tiedShown = Dictionary(uniqueKeysWithValues: zip([early.ruleID, late.ruleID], tied))
            #expect(NativeBudgetEnvelopeFiguresSection.mostOver([early, late], times: tiedShown) == late)
        }

        private func contribution(
            _ id: EntityID<VeyrandiCore.Category>, first: String, second: String, change: String
        ) throws -> NativeAnalyticsContribution {
            NativeAnalyticsContribution(
                categoryID: id, name: "Category", first: try euros(first), second: try euros(second),
                change: try euros(change), estimates: .init(previous: false, current: false), events: [])
        }

        @Test("Week-over-week contributions are listed by their change in time, not in money")
        func weekContributionsInTime() throws {
            let time = try pay("10", then: "40", from: september(8))
            let (shop, rent, other) = (
                EntityID<VeyrandiCore.Category>(), EntityID<VeyrandiCore.Category>(), EntityID<VeyrandiCore.Category>()
            )
            let rows = [
                try contribution(shop, first: "0", second: "100", change: "100"),
                try contribution(rent, first: "100", second: "20", change: "-80"),
            ]
            let weeks = NativeAnalyticsWeekComparison(
                first: try FinancialDateRange(start: september(1), end: september(7)),
                second: try FinancialDateRange(start: september(8), end: september(14)), firstTotal: try euros("100"),
                secondTotal: try euros("440"), change: try euros("340"), contributions: rows,
                estimates: .init(previous: false, current: false), holdsImported: false,
                firstLife: report([try part(.expense, "100", day: 3, category: rent)]),
                secondLife: report([
                    try part(.expense, "100", day: 10, category: shop),
                    try part(.expense, "20", day: 10, category: rent),
                    try part(.expense, "320", day: 10, category: other),
                ]))
            let shown = try #require(NativeAnalyticsWeekHours.of(weeks, figures(time)))
            #expect(shown.contributions == [rows[1], rows[0]])
            let level = try #require(NativeAnalyticsWeekHours.of(weeks, figures(try flat())))
            #expect(level.contributions == rows)
        }

        private func week(_ first: Int, _ last: Int, _ amount: String) throws -> NativeMonthStory.Week {
            NativeMonthStory.Week(
                firstDay: first, lastDay: last,
                dates: try FinancialDateRange(start: september(first), end: september(last)),
                spending: try euros(amount), covered: true, records: [])
        }

        @Test("Two weeks with the same time are told apart by money")
        func busiestWeekTie() throws {
            let time = try pay("10", then: "20", from: september(10))
            let early = try week(1, 7, "200")
            let late = try week(15, 21, "400")
            let story = NativeMonthStory(
                period: try FinancialDateRange(start: september(1), end: september(30)), income: try euros("0"),
                spending: try euros("600"), incomeRecords: 0, spendingRecords: 2, categories: [], weeks: [early, late],
                isComplete: true, coveredDays: 30, monthDays: 30, busiestWeek: late)
            let parts = report([try part(.expense, "200", day: 3), try part(.expense, "400", day: 17)])
            let hours = NativeMonthStoryHours(story: story, parts: parts, basis: FigureBasis(time))
            #expect(hours.weeks[1] == hours.weeks[15])
            #expect(try hours.busiest(story) == late)
        }

        private func calendarDay(
            _ day: Int, _ money: String, _ parts: [NativeLifeTimePart]
        ) throws -> NativeCalendarDay {
            NativeCalendarDay(
                date: try september(day), spending: try euros(money), estimated: false, isFuture: false, eventIDs: [],
                life: report(parts))
        }

        @Test("The calendar month block holds its zero days, and one that differs in time sends the month to money")
        func calendarZeroDays() throws {
            let time = try pay("10", then: "20", from: september(10))
            let spent = try calendarDay(20, "40", [try part(.expense, "40", day: 20)])
            let quiet = try calendarDay(21, "0", [])
            let month = { (days: [NativeCalendarDay]) in
                NativeCalendarMonth(
                    month: try NativeStoryMonth(year: 2026, month: 9), leadingBlanks: 0, days: days,
                    spending: try self.euros("40"), estimated: false, life: self.report([]))
            }
            let shown = NativeCalendarGrid.times(try month([spent, quiet]), figures: figures(time))
            #expect(shown[try september(20)]?.shown == "2 h")
            #expect(shown[try september(21)]?.shown == "0 h")
            let refunded = try calendarDay(
                22, "0",
                [
                    try part(.expense, "100", day: 22),
                    NativeLifeTimePart(
                        kind: .refund, amount: try hours("100"), currency: .eur, date: try september(22),
                        valuation: try september(3)),
                ])
            #expect(NativeCalendarGrid.times(try month([spent, refunded]), figures: figures(time)).isEmpty)
        }

        @Test("The budget chart labels its limit in the unit of its readouts")
        func budgetChartLimit() throws {
            let expenses: [NativeBudgetPreviewFixture.Expense] = [.init(amount: "100", month: 9, day: 5)]
            let pace = try NativeBudgetPreviewFixture.pace(limit: "200", expenses: expenses)
            let plotted = try #require(
                NativeBudgetPaceHours(pace: pace, figures: figures(try flat()), today: try september(24)))
            #expect(plotted.limitText == "10 h")
            #expect(!plotted.cumulative.isEmpty)
            #expect(
                plotted.cumulative.indices.allSatisfy {
                    plotted.spoken($0).hasSuffix("hours") || plotted.spoken($0).hasSuffix("hour")
                })
        }

        @Test("The story flow sentence names income in its phrase form")
        func storyFlowPhrase() throws {
            let times = try #require(
                figures(try flat()).times([
                    FigureEntry(hours: try hours("8"), money: try hours("160"), as: .income, estimated: false),
                    FigureEntry(hours: try hours("3"), money: try hours("60"), as: .level, estimated: true),
                ]))
            #expect(
                NativeStoryBody.flowLabel(times, locale: english)
                    == "You earned the equivalent of 8 hours and spent about 3 hours.")
            #expect(!times[0].phrase.shown.contains("+"))
        }

        private func tripRow(_ planned: String, spent: String, on day: Int) throws -> NativeTripCategorySpending.Row {
            NativeTripCategorySpending.Row(
                category: EntityID<VeyrandiCore.Category>(), planned: try Money(planned, currency: .eur),
                spent: try Money(spent, currency: .eur), life: report([try part(.expense, spent, day: day)]))
        }

        @Test("Trip category rows are one block, and a row over in time but under in money sends them to money")
        func tripCategoryRows() throws {
            let row = try tripRow("100", spent: "90", on: 1)
            let shown = try #require(
                NativeTripCategoryPlanSection.times([row], on: try september(5), figures: figures(try flat())))
            #expect(shown[row.category]?.shown == "4.5 h spent of 5 h planned")
            let changed = try pay("10", then: "20", from: september(3))
            let other = try tripRow("100", spent: "20", on: 4)
            #expect(
                NativeTripCategoryPlanSection.times([other, row], on: try september(5), figures: figures(changed))
                    == nil)
        }

        @Test("The goals tile marks its time figures when the goal is an estimate")
        func goalEstimate() throws {
            let amounts = [
                try Money("540", currency: .eur), try Money("1040", currency: .eur), try Money("360", currency: .eur),
            ]
            let marked = try #require(
                NativeOverviewTile.goalTimes(
                    amounts, estimated: true, on: try september(5), figures: figures(try flat())))
            #expect(marked.map(\.shown) == ["\u{2248}\u{00A0}27 h", "\u{2248}\u{00A0}6.5 wd", "\u{2248}\u{00A0}18 h"])
            let exact = try #require(
                NativeOverviewTile.goalTimes(
                    amounts, estimated: false, on: try september(5), figures: figures(try flat())))
            #expect(exact.map(\.shown) == ["27 h", "6.5 wd", "18 h"])
        }

        @Test("A planned money total speaks its estimate as a word, not as a sign")
        func plannedSpokenEstimate() throws {
            let text = NativePlannedText(locale: english, hidden: false, figures: nil, today: try september(26))
            let day = try NativePlannedDay(date: try september(26), items: [try item("45", estimate: true)])
            #expect(text.total(day) == "\u{2248}\u{00A0}\u{20AC}45.00")
            let spoken = try #require(text.spokenTotal(day))
            #expect(spoken.hasPrefix("About "))
            #expect(!spoken.contains("\u{2248}"))
        }

        @Test("An envelope row and its over sentence mark a converted row's estimate in money")
        func envelopeMoneyEstimate() throws {
            let over = try envelope("-65.85", estimated: true)
            let status = NativeBudgetEnvelopeFiguresSection.moneyStatus(
                over, remaining: try #require(over.remaining), locale: english)
            #expect(status.shown == "Over \u{2248}\u{00A0}\u{20AC}65.85")
            #expect(status.spoken.hasPrefix("Over about "))
            let left = try envelope("100")
            #expect(
                NativeBudgetEnvelopeFiguresSection.moneyStatus(
                    left, remaining: try #require(left.remaining), locale: english
                )
                .shown == "\u{20AC}100.00 left")
            let sentence = try #require(NativeBudgetEnvelopeFiguresSection.over(over, time: nil, locale: english))
            #expect(sentence.shown == "\u{2248}\u{00A0}\u{20AC}65.85")
            let label = NativeBudgetEnvelopeFiguresSection.overLabel(over, spoken: sentence.spoken, locale: english)
            #expect(label.hasPrefix("Over by about ") && label.hasSuffix(" in Food."))
            #expect(!label.contains("  "))
        }

        @Test("The transaction summary keeps the minus of a net refund expense in time")
        func netRefundSummary() throws {
            let time = try pay("10", then: "20", from: september(10))
            let flow = time.flow([try part(.refund, "40", day: 20)])
            let line = NativeTransactionTotals.Line(
                income: try Money("0", currency: .eur), expense: try Money("-40", currency: .eur),
                difference: try Money("40", currency: .eur))
            let entries = try #require(NativeTransactionSummary.entries([flow], lines: [line]))
            let shown = try #require(figures(time).times(entries))
            #expect(shown.map(\.shown) == ["0 h", "\u{2212}2 h", "+2 h"])
        }
    }
#endif
