#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @MainActor struct NativeLifeTimeBlockTests {
        private let english = Locale(identifier: "en_US")
        private let russian = Locale(identifier: "ru_RU")

        private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }
        private func september(_ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: day) }

        private func figures(_ lifeTime: NativeLifeTime, locale: Locale? = nil) -> FigureRenderer {
            FigureRenderer(selected: true, lifeTime: lifeTime, hidden: false, locale: locale ?? english)
        }

        private func flat() throws -> NativeLifeTime {
            try #require(NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: nil))
        }

        private func part(_ kind: NativeLifeTimePart.Kind, _ amount: String, day: Int) throws -> NativeLifeTimePart {
            .init(kind: kind, amount: try hours(amount), currency: .eur, date: try september(day))
        }

        @Test("The budget row says what is left and what is over in time")
        func budgetRow() throws {
            let renderer = figures(try flat())
            let left = NativeBudgetPaceText.status(
                try hours("30"), money: try hours("600"), estimated: false, figures: renderer)
            #expect(left?.shown == "30 h left")
            let over = NativeBudgetPaceText.status(
                try hours("-8"), money: try hours("-160"), estimated: false, figures: renderer)
            #expect(over?.shown == "Over 8 h")
            #expect(NativeBudgetPaceText.status(nil, money: nil, estimated: false, figures: renderer) == nil)
            #expect(
                NativeBudgetPaceText.status(
                    try hours("30"), money: try hours("-10"), estimated: false, figures: renderer) == nil)
            let estimated = NativeBudgetPaceText.status(
                try hours("30"), money: try hours("600"), estimated: true, figures: renderer)
            #expect(estimated?.shown == "\u{2248}\u{00A0}30 h left")
            #expect(estimated?.spoken.hasPrefix("About ") == true)
            let russian = NativeBudgetPaceText.status(
                try hours("30"), money: try hours("600"), estimated: true,
                figures: figures(try flat(), locale: russian))
            #expect(russian?.spoken.hasPrefix("Осталось примерно") == true)
            let estimate = try #require(NativeBudgetFigure(try euros("410.47"), converted: true))
            #expect(NativeBudgetPaceText.over(estimate, locale: english, spoken: true).hasPrefix("Over about "))
            #expect(NativeBudgetPaceText.left(estimate, locale: english, spoken: true).hasPrefix("About "))
            let money = FigureRenderer(selected: false, lifeTime: try flat(), hidden: false, locale: english)
            #expect(
                NativeBudgetPaceText.status(try hours("30"), money: try hours("600"), estimated: false, figures: money)
                    == nil)
        }

        @Test("The gate shows each figure of a block in time only when its sign and zero follow money")
        func gateRoles() throws {
            let gate = figures(try flat())
            let meanings: [NativeFigure.Meaning] = [.cost, .income, .level, .change]
            for meaning in meanings {
                #expect(
                    gate.text(FigureEntry(hours: try hours("2"), money: try hours("40"), as: meaning, estimated: false))
                        != nil)
                #expect(
                    gate.text(
                        FigureEntry(hours: try hours("2"), money: try hours("-40"), as: meaning, estimated: false))
                        == nil)
                #expect(
                    gate.text(FigureEntry(hours: .zero, money: try hours("40"), as: meaning, estimated: false)) == nil)
                #expect(gate.text(FigureEntry(hours: try hours("2"), money: nil, as: meaning, estimated: false)) == nil)
                #expect(
                    gate.text(FigureEntry(hours: nil, money: try hours("40"), as: meaning, estimated: false)) == nil)
            }
            let agreeing = FigureEntry(hours: try hours("2"), money: try hours("40"), as: .level, estimated: false)
            let differing = FigureEntry(hours: try hours("-1"), money: try hours("10"), as: .change, estimated: false)
            #expect(gate.texts([agreeing]) != nil)
            #expect(gate.texts([agreeing, differing]) == nil)
            #expect(gate.times([agreeing], states: [FigureState(time: try hours("1"), money: try hours("-1"))]) == nil)
            let start = try #require(
                gate.text(FigureEntry(hours: try hours("2"), money: try hours("40"), as: .level, estimated: true)))
            #expect(start.shown == "\u{2248}\u{00A0}2 h")
            #expect(start.spoken.hasPrefix("About "))
            let inside = try #require(
                gate.text(
                    FigureEntry(
                        hours: try hours("2"), money: try hours("40"), as: .level, estimated: true, phrase: true)))
            #expect(inside.spoken.hasPrefix("about "))
            let money = FigureRenderer(selected: false, lifeTime: try flat(), hidden: false, locale: english)
            #expect(money.text(agreeing) == nil)
            let hidden = FigureRenderer(selected: true, lifeTime: try flat(), hidden: true, locale: english)
            #expect(hidden.text(agreeing) == nil)
        }

        @Test("Ranked rows follow time and fall back to money when one row differs")
        func rankedGate() throws {
            let time = try pay("10", then: "20", from: september(10))
            let housing = EntityID<VeyrandiCore.Category>()
            let food = EntityID<VeyrandiCore.Category>()
            let categories = [try category(housing, "520", percent: "52"), try category(food, "480", percent: "48")]
            let ranked = try #require(figures(time).ranked(categories, hours: [try hours("26"), try hours("48")]))
            #expect(ranked.map(\.category.categoryID) == [food, housing])
            #expect(ranked.map(\.category.compactPercent) == [try ExactDecimal("65"), try ExactDecimal("35")])
            #expect(figures(time).ranked(categories, hours: [try hours("26"), nil]) == nil)
            #expect(figures(time).ranked(categories, hours: [try hours("26"), try hours("-1")]) == nil)
            let money = FigureRenderer(selected: false, lifeTime: time, hidden: false, locale: english)
            #expect(money.ranked(categories, hours: [try hours("26"), try hours("48")]) == nil)
        }

        @Test("The day readout block shows money in each part when the day differs in time")
        func dayBlock() throws {
            let time = try pay("40", then: "20", from: september(10))
            let food = EntityID<VeyrandiCore.Category>()
            let expense = NativeLifeTimePart(
                kind: .expense, amount: try hours("100"), currency: .eur, date: try september(20), category: food)
            let refund = NativeLifeTimePart(
                kind: .refund, amount: try hours("110"), currency: .eur, date: try september(20),
                valuation: try september(5), category: food)
            let day = { (parts: [NativeLifeTimePart], net: String) in
                NativeOverviewDay(
                    date: try self.september(20), income: try self.euros("0"), expense: try self.euros("100"),
                    netSpending: try self.euros(net), eventIDs: [], canSelect: true, complete: true,
                    expenseEstimated: false, incomeEstimated: false, holdsImported: false,
                    life: NativeLifeTimeReportParts(parts: parts, incomeComplete: true, expenseComplete: true))
            }
            let mixed = try day([expense, refund], "-10")
            #expect(mixed.time(figures(time), parts: [try category(food, "-10", percent: "100")]) == nil)
            let plain = try day([expense], "100")
            let shown = try #require(plain.time(figures(time), parts: [try category(food, "100", percent: "100")]))
            #expect(shown.spent.shown == "5 h")
            #expect(shown.parts.map { $0?.shown } == ["5 h"])
            #expect(plain.time(figures(time), parts: [try category(food, "90", percent: "100")]) != nil)
            #expect(plain.time(figures(time), parts: [try category(food, "-1", percent: "100")]) == nil)
        }

        @Test("A week whose only record is a refund keeps its minus in time")
        func negativeWeek() throws {
            let time = try flat()
            let week = try #require(
                NativeOverviewTile.weekTimes(
                    time.flow([try part(.refund, "120", day: 8)]), time.flow([]),
                    money: (try hours("-120"), try hours("-120")), estimates: .init(previous: false, current: false),
                    figures: figures(time)
                ))
            #expect(week.total.shown == "\u{2212}6 h")
            #expect(week.change?.hours == (try hours("-6")))
        }

        @Test func onlyTheWeekChangeInheritsAPreviousEstimate() throws {
            let time = try flat()
            let week = try #require(
                NativeOverviewTile.weekTimes(
                    time.flow([try part(.expense, "120", day: 8)]), time.flow([try part(.expense, "100", day: 1)]),
                    money: (try hours("120"), try hours("20")), estimates: .init(previous: true, current: false),
                    figures: figures(time)))
            #expect(week.total.shown == "6 h")
            #expect(week.change?.shown.hasPrefix("≈\u{00A0}") == true)
            #expect(week.change?.spoken.localizedCaseInsensitiveContains("about") == true)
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

        private func raised() throws -> NativeLifeTime { try pay("10", then: "20", from: september(5)) }

        private func euros(_ value: String) throws -> ExactQuantity {
            ExactQuantity(value: try hours(value), unit: .money(.eur))
        }

        @Test("A week change whose sign differs in time shows money")
        func weekChangeFollowsMoney() throws {
            let time = try raised()
            let week = NativeOverviewTile.weekTimes(
                time.flow([try part(.expense, "120", day: 8)]), time.flow([try part(.expense, "100", day: 1)]),
                money: (try hours("120"), try hours("20")), estimates: .init(previous: false, current: false),
                figures: figures(time))
            #expect(week == nil)
        }

        @Test("A week net whose sign differs in time shows money")
        func weekNetFollowsMoney() throws {
            let time = try raised()
            let parts = [try part(.expense, "100", day: 1), try part(.refund, "110", day: 8)]
            #expect(time.flow(parts).expense?.isNegative == false)
            let week = NativeOverviewTile.weekTimes(
                time.flow(parts), time.flow([]), money: (try hours("-10"), nil),
                estimates: .init(previous: false, current: false), figures: figures(time))
            #expect(week == nil)
        }

        @Test("A cash flow block whose difference has another sign in time shows money")
        func cashFlowFollowsMoney() throws {
            let time = try raised()
            let parts = [try part(.expense, "990", day: 2), try part(.income, "1000", day: 20)]
            let hours = NativeAnalyticsHours(
                parts, incomeComplete: true, expenseComplete: true, basis: FigureBasis(time))
            #expect(hours.difference == (try self.hours("-49")))
            let exact = NativeAnalyticsEstimate(income: false, expense: false, difference: false)
            let differing = (try euros("1000"), try euros("990"), try euros("10"))
            #expect(hours.texts(figures(time), money: differing, estimated: exact) == nil)
            let agreeing = try #require(
                hours.texts(
                    figures(time), money: (try euros("1000"), try euros("1100"), try euros("-100")), estimated: exact))
            #expect(agreeing[2].shown == "\u{2212}6.1 wd")
        }

        @Test("The Planning lead sentence shows money when the selected day differs in time")
        func leadSentenceDay() throws {
            let expenses: [NativeBudgetPreviewFixture.Expense] = [
                .init(amount: "1300", month: 9, day: 5), .init(amount: "900", month: 9, day: 20),
            ]
            let lead = try NativeBudgetPreviewFixture.lead(limit: "1200", expenses: expenses).lead
            let gate = figures(try pay("40", then: "10", from: september(10)))
            #expect(NativePlanningLeadSentence.time(lead, day: nil, figures: gate)?.left == (try hours("-2.5")))
            let first = try #require(lead.pace.days.first { $0.day == (try? september(5)) })
            #expect(NativePlanningLeadSentence.time(lead, day: first, figures: gate) == nil)
            let last = try #require(lead.pace.days.first { $0.day == (try? september(20)) })
            #expect(NativePlanningLeadSentence.time(lead, day: last, figures: gate)?.left == (try hours("-2.5")))
        }

        @Test("The pace views value a future period at the pay of the current day")
        func futurePeriodViews() throws {
            let october = try NativeBudgetPreviewFixture.pace(
                limit: "1200", expenses: [], periodMonth: 10, today: (9, 24))
            #expect(october.today == nil)
            let time = try pay("20", then: "40", from: FinancialDate(year: 2026, month: 10, day: 15))
            let plotted = try #require(
                NativeBudgetPaceHours(pace: october, figures: figures(time), today: try september(24)))
            #expect(plotted.time.limit == (try hours("60")))
            #expect(NativeBudgetPaceHours(pace: october, figures: figures(time), today: nil) == nil)
        }

        private func category(
            _ id: EntityID<VeyrandiCore.Category>, _ amount: String, percent: String
        ) throws -> NativeOverviewCategory {
            NativeOverviewCategory(
                categoryID: id, isOther: false, name: "Category", amount: try euros(amount), share: nil, percent: nil,
                compactPercent: try ExactDecimal(percent), eventIDs: [], complete: true, isEstimated: false)
        }

        @Test("The Analytics spectrum shares and widths come from time values")
        func spectrumShares() throws {
            let time = try pay("10", then: "20", from: september(10))
            let housing = EntityID<VeyrandiCore.Category>()
            let food = EntityID<VeyrandiCore.Category>()
            let spend = { (amount: String, day: Int, id: EntityID<VeyrandiCore.Category>) in
                NativeLifeTimePart(
                    kind: .expense, amount: try self.hours(amount), currency: .eur, date: try self.september(day),
                    category: id)
            }
            let parts = [try spend("520", 2, housing), try spend("480", 20, food)]
            let analytics = NativeAnalyticsHours(
                parts, incomeComplete: true, expenseComplete: true, basis: FigureBasis(time))
            let categories = [try category(housing, "520", percent: "52"), try category(food, "480", percent: "48")]
            let block = try #require(
                analytics.spectrum(categories, total: try euros("1000"), estimated: false, figures(time)))
            let keys = categories.map(\.selectionKey)
            #expect(keys.map { block.percents[$0] } == [try ExactDecimal("68"), try ExactDecimal("32")])
            #expect(keys.map { block.hours[$0] } == [try hours("52"), try hours("24")])
        }

        @Test("The Overview cash flow block shows money when its difference has another sign in time")
        func readoutBlock() throws {
            let report = NativeLifeTimeReportParts(
                parts: [try part(.expense, "990", day: 2), try part(.income, "1000", day: 20)], incomeComplete: true,
                expenseComplete: true)
            let query = try NativeOverviewQuery(
                period: FinancialDateRange(start: september(1), end: september(30)), today: september(24),
                firstWeekday: 2, reportingCurrency: .eur, rates: [], valuationInstant: Date(timeIntervalSince1970: 0),
                timeZone: .gmt)
            let totals = (expense: try hours("990"), income: try hours("1000"), difference: try hours("10"))
            let readout = { (basis: NativeLifeTime) in
                NativeOverviewReadoutTime(life: report, basis: FigureBasis(basis), query: query, totals: totals)
            }
            let flat = try flat()
            let shown = try #require(readout(flat).month(figures(flat)))
            #expect(shown.count == 4)
            #expect(shown[3].shown == "+30 min")
            #expect(readout(try raised()).month(figures(try raised())) == nil)
            let marked = try #require(
                readout(flat).month(figures(flat), estimates: .init(expense: true, average: true)))
            #expect(marked.map { $0.shown.hasPrefix("\u{2248}") } == [true, false, true, false])
        }

        @Test("The budget sentence names a time limit as a whole phrase")
        func limitPhrase() throws {
            let entries = [
                FigureEntry(hours: try hours("20"), money: try hours("20"), as: .level, estimated: false),
                FigureEntry(hours: try hours("60"), money: try hours("60"), as: .level, estimated: false),
            ]
            let flat = try flat()
            let english = figures(flat).times(entries)?.map(\.limit.shown)
            #expect(english == ["20\u{2011}hour", "7.5\u{2011}work\u{2011}day"])
            let inRussian = figures(flat, locale: russian).times(entries)?.map(\.limit.shown)
            #expect(inRussian == ["20 часов", "7,5 рабочего дня"])
        }
    }

    extension NativeLifeTimeBlockTests {
        private func report(_ parts: [NativeLifeTimePart]) -> NativeLifeTimeReportParts {
            NativeLifeTimeReportParts(parts: parts, incomeComplete: true, expenseComplete: true)
        }

        private func place(_ name: String, _ amount: String, day: Int) throws -> NativePlaceRow {
            NativePlaceRow(
                id: EntityID<Place>(), name: name, address: nil, location: try GeoLocation(latitude: 1, longitude: 1),
                total: try euros(amount), isEstimated: false, recordCount: 1, latestRecord: try september(day),
                category: nil, hasOtherCategories: false, events: [],
                life: report([try part(.expense, amount, day: day)]))
        }

        @Test("Places rank by time with each record valued at its own date")
        func placesOrder() throws {
            let time = try pay("10", then: "20", from: september(10))
            let places = [try place("Market", "400", day: 20), try place("Cafe", "300", day: 2)]
            let ranked = NativePlacesList.ranked(places, figures: figures(time))
            #expect(ranked.places.map(\.name) == ["Cafe", "Market"])
            #expect(ranked.times?[places[1].id]?.shown == "30 h")
            let inMoney = FigureRenderer(selected: false, lifeTime: time, hidden: false, locale: english)
            let money = NativePlacesList.ranked(places, figures: inMoney)
            #expect(money.places.map(\.name) == ["Market", "Cafe"])
            #expect(money.times == nil)
        }

        private func charge(
            _ id: EntityID<Subscription>, _ amount: String, day: Int
        ) throws -> NativeSubscriptionCharge {
            NativeSubscriptionCharge(
                subscriptionID: id, name: "Plan", date: try september(day), amount: try Money(amount, currency: .eur))
        }

        @Test("Calendar charges are valued at their own dates, and the cost card ranks its rows by time")
        func calendarCostOrder() throws {
            let time = try pay("10", then: "20", from: september(10))
            let music = EntityID<Subscription>()
            let cloud = EntityID<Subscription>()
            let rows = [
                NativeSubscriptionMonthCostRow(
                    subscriptionID: cloud, name: "Cloud", date: try september(20),
                    amount: try Money("400", currency: .eur), charges: [try charge(cloud, "400", day: 20)],
                    percent: nil),
                NativeSubscriptionMonthCostRow(
                    subscriptionID: music, name: "Music", date: try september(2),
                    amount: try Money("300", currency: .eur),
                    charges: [try charge(music, "100", day: 2), try charge(music, "200", day: 3)], percent: nil),
            ]
            let valued = NativePlannedCalendarRequest.rowHours(rows, lifeTime: time, today: try september(24))
            #expect(valued[music] == (try hours("30")))
            #expect(valued[cloud] == (try hours("20")))
            let early = NativePlannedCalendarRequest.rowHours(rows, lifeTime: time, today: try september(5))
            #expect(early[cloud] == (try hours("40")))
            let cost = NativeSubscriptionMonthCost(
                month: try NativeStoryMonth(year: 2026, month: 9), total: try Money("700", currency: .eur), rows: rows,
                otherCurrency: [], gaps: [])
            let shown = try #require(NativeCalendarCostTime(cost: cost, hours: valued, figures: figures(time)))
            #expect(shown.order.map(\.name) == ["Music", "Cloud"])
            #expect(shown.rows[music]?.shown == "30 h")
        }

        @Test("The budget chart shows money when it crosses its limit on another day in time")
        func budgetChartCrossing() throws {
            let expenses: [NativeBudgetPreviewFixture.Expense] = [
                .init(amount: "1300", month: 9, day: 5), .init(amount: "900", month: 9, day: 20),
            ]
            let pace = try NativeBudgetPreviewFixture.pace(limit: "1200", expenses: expenses)
            let changed = try pay("40", then: "10", from: september(10))
            #expect(pace.shownTime(in: changed, today: try september(24)) != nil)
            #expect(NativeBudgetPaceHours(pace: pace, figures: figures(changed), today: try september(24)) == nil)
            let plotted = try #require(
                NativeBudgetPaceHours(pace: pace, figures: figures(try flat()), today: try september(24)))
            #expect(plotted.time.limit == (try hours("60")))
        }

        @Test("An even pace that differs in time sends the pace to money")
        func failedEvenPace() throws {
            let expenses: [NativeBudgetPreviewFixture.Expense] = [.init(amount: "250", month: 9, day: 5)]
            let pace = try NativeBudgetPreviewFixture.pace(limit: "1200", expenses: expenses)
            let changed = try pay("10", then: "40", from: september(10))
            #expect(pace.evenTime(in: changed, today: try september(24)) == nil)
            #expect(pace.shownTime(in: changed, today: try september(24)) == nil)
            #expect(pace.evenTime(in: try flat(), today: try september(24)) != nil)
        }

        private func envelope(_ remaining: String, estimated: Bool = false) throws -> NativeBudgetEnvelopeFigures {
            let limit = try Money("400", currency: .eur)
            return NativeBudgetEnvelopeFigures(
                ruleID: EntityID<BudgetRule>(), categoryID: EntityID<VeyrandiCore.Category>(), name: "Food",
                limit: limit, capacity: limit, spent: nil, remaining: nil, available: nil,
                isOver: remaining.hasPrefix("-"), exactRemaining: try euros(remaining), isEstimated: estimated)
        }

        private func budgetTime(spent: String) throws -> NativeBudgetTime {
            try #require(
                NativeBudgetTime(
                    limit: try hours("400"), currency: .eur, days: [try september(5)],
                    parts: [try part(.expense, spent, day: 5)], basis: try september(24), in: try flat()))
        }

        @Test("Envelope rows are one block: one row whose sign differs in time sends every row to money")
        func envelopeRows() throws {
            let rows = [try envelope("300"), try envelope("100")]
            let gate = figures(try flat())
            let agreeing = [
                rows[0].ruleID: try budgetTime(spent: "100"), rows[1].ruleID: try budgetTime(spent: "300"),
            ]
            let shown = try #require(
                gate.block { _ in NativeBudgetEnvelopeFiguresSection.block(rows, times: agreeing) })
            #expect(shown.map(\.shown) == ["15 h", "5 h"])
            let differing = [
                rows[0].ruleID: try budgetTime(spent: "100"), rows[1].ruleID: try budgetTime(spent: "500"),
            ]
            #expect(gate.block { _ in NativeBudgetEnvelopeFiguresSection.block(rows, times: differing) } == nil)
        }

        @Test("A spectrum of more than five categories values the Other group at the dates of its own records")
        func largeSpectrum() throws {
            let time = try pay("10", then: "20", from: september(10))
            let ids = (0..<6).map { _ in EntityID<VeyrandiCore.Category>() }
            let amounts = ["300", "250", "200", "150", "60", "40"]
            let days = [20, 20, 20, 20, 2, 2]
            let parts = try (0..<6).map { index in
                NativeLifeTimePart(
                    kind: .expense, amount: try hours(amounts[index]), currency: .eur,
                    date: try september(days[index]), category: ids[index])
            }
            let analytics = NativeAnalyticsHours(
                parts, incomeComplete: true, expenseComplete: true, basis: FigureBasis(time))
            let percents = ["30", "25", "20", "15", "6", "4"]
            let categories = try (0..<6).map { try category(ids[$0], amounts[$0], percent: percents[$0]) }
            let block = try #require(
                analytics.spectrum(categories, total: try euros("1000"), estimated: false, figures(time)))
            #expect(block.groups.count == 5)
            let other = try #require(block.groups.first { $0.isOther })
            #expect(block.hours[other.selectionKey] == (try hours("10")))
        }

        private func week(_ first: Int, _ last: Int, _ amount: String) throws -> NativeMonthStory.Week {
            NativeMonthStory.Week(
                firstDay: first, lastDay: last,
                dates: try FinancialDateRange(start: september(first), end: september(last)),
                spending: try euros(amount), covered: true, records: [])
        }

        @Test("The month story ranks its busiest week by time and marks converted weeks as estimates")
        func storyBlocks() throws {
            let time = try pay("10", then: "20", from: september(10))
            let early = try week(1, 7, "400")
            let late = try week(15, 21, "500")
            let story = NativeMonthStory(
                period: try FinancialDateRange(start: september(1), end: september(30)), income: try euros("0"),
                spending: try euros("900"), incomeRecords: 0, spendingRecords: 2, categories: [], weeks: [early, late],
                isComplete: true, coveredDays: 30, monthDays: 30, busiestWeek: late)
            let parts = report([try part(.expense, "400", day: 3), try part(.expense, "500", day: 17)])
            let hours = NativeMonthStoryHours(story: story, parts: parts, basis: FigureBasis(time))
            #expect(hours.weeks[1] == (try self.hours("40")))
            #expect(hours.weeks[15] == (try self.hours("25")))
            #expect(try hours.busiest(story) == early)
            let level = NativeMonthStoryHours(story: story, parts: parts, basis: FigureBasis(try flat()))
            #expect(try level.busiest(story) == late)
        }

        private func expense(_ amount: String, _ currency: Currency, day: Int) throws -> LedgerEvent {
            let space = SpaceID()
            let instant = Date(timeIntervalSince1970: 1_790_208_000)
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let account = try Account(metadata: metadata, name: "Checking", type: .bank)
            let unit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: account.id), currency: currency)
            let money = try Money(amount, currency: currency)
            let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
            let movement = try AccountMovement(
                metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: money.negated())
            return try LedgerEvent(
                metadata: metadata, dates: .init(financialDate: try september(day), recordedAt: instant),
                content: .init(components: [component], movements: [movement]))
        }

        @Test("A calendar day shows its rows in money when one row has no time equivalent")
        func calendarDayBlock() throws {
            let gate = figures(try flat())
            let euro = try expense("40", .eur, day: 15)
            #expect(NativeCalendarDaySection.rowsFollow([euro], refunds: nil, figures: gate))
            let lari = try expense("40", .gel, day: 15)
            #expect(!NativeCalendarDaySection.rowsFollow([euro, lari], refunds: nil, figures: gate))
            #expect(NativeCalendarDaySection.rowsFollow([], refunds: nil, figures: gate))
        }

        private func comparison(
            _ first: String, _ second: String, change: String
        ) throws -> NativeAnalyticsWeekComparison {
            NativeAnalyticsWeekComparison(
                first: try FinancialDateRange(start: september(1), end: september(7)),
                second: try FinancialDateRange(start: september(8), end: september(14)), firstTotal: try euros(first),
                secondTotal: try euros(second), change: try euros(change), contributions: [],
                estimates: .init(previous: false, current: false), holdsImported: false,
                firstLife: report([try part(.expense, first, day: 3)]),
                secondLife: report([try part(.expense, second, day: 10)]))
        }

        @Test("A week-over-week block shows money when its change has another sign in time")
        func weekOverWeekBlock() throws {
            let weeks = try comparison("100", "120", change: "20")
            let level = try #require(NativeAnalyticsWeekHours.of(weeks, figures(try flat())))
            #expect([level.previous, level.current, level.change].map(\.shown) == ["5 h", "6 h", "1 h"])
            #expect(NativeAnalyticsWeekHours.of(weeks, figures(try pay("10", then: "40", from: september(8)))) == nil)
        }
    }
#endif
