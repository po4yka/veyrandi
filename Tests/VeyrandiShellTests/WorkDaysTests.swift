#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @MainActor
    @Suite("Work days of a period")
    struct WorkDaysTests {
        private func figures(hidden: Bool = false) throws -> FigureRenderer {
            let dataset = try NativeOverviewSampleDataset(
                scope: .init(ownerID: EntityID<LocalIdentity>(), spaceID: SpaceID()), deviceID: UUID())
            let lifeTime = try #require(
                NativeLifeTime(
                    settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [],
                    rates: dataset.manualRates().map(\.basis)))
            return FigureRenderer(
                selected: false, lifeTime: lifeTime, hidden: hidden, locale: Locale(identifier: "en_US")
            ).inTime
        }

        private func report(monthsAgo: Int = 0) async throws -> NativeAnalyticsReport {
            let (read, dataset) = try await SeededOverview.seeded()
            let today = dataset.referenceDate
            let scope = try NativeAnalyticsScope(range: .month, containing: today, firstWeekday: 1)
                .stepped(by: -monthsAgo)
            return try NativeAnalyticsProjection.calculate(
                .init(
                    read: read, scope: scope, today: today, reportingCurrency: dataset.reportingCurrency,
                    rates: dataset.manualRates().map(\.basis)))
        }

        private func number(_ value: ExactRational?) throws -> Double {
            try #require(value.flatMap(OverviewChartGeometry.number))
        }

        private func report(
            _ full: NativeAnalyticsReport, parts: [NativeLifeTimePart], incomeComplete: Bool = true,
            categories: [NativeOverviewCategory]? = nil
        ) -> NativeAnalyticsReport {
            NativeAnalyticsReport(
                covered: full.covered, income: full.income, expense: full.expense, difference: full.difference,
                categories: categories ?? full.categories, accounts: full.accounts, rows: full.rows, days: full.days,
                averageDailySpending: full.averageDailySpending, incomeEvents: full.incomeEvents,
                rowsAreDays: full.rowsAreDays, comparison: full.comparison, estimate: full.estimate, gaps: full.gaps,
                missingRateRows: full.missingRateRows,
                life: .init(parts: parts, incomeComplete: incomeComplete, expenseComplete: true),
                holdsImported: full.holdsImported, timeline: full.timeline)
        }

        private func income(_ hours: ExactRational, in full: NativeAnalyticsReport) throws -> NativeAnalyticsReport {
            let earned = try NativeLifeTimePart(
                kind: .income, amount: hours.multiplied(by: ExactRational(ExactDecimal("20"))), currency: .eur,
                date: full.covered.start)
            return report(full, parts: full.life.parts.filter { $0.kind != .income } + [earned])
        }

        @Test("The passes add up to the cost and the income of the report at one rate")
        func totals() async throws {
            let report = try await report()
            let work = try #require(WorkDays(report, try figures()))
            let expense = try number(report.expense?.value) / 160
            let income = try number(report.income?.value) / 160
            #expect(abs(work.thread.spent - expense) < 0.01)
            #expect(abs(try #require(work.thread.earned) - income) < 0.01)
            #expect(work.parts.count == work.thread.parts.count)
            #expect(work.parts.first?.category != nil)
            #expect(work.isDeficit == (income < expense))
            #expect((work.thread.left > 0) == (income > expense))
        }

        @Test("The line travels one height for each day, also through a turn", arguments: [1, 3, 22])
        func winding(passes: Int) {
            let winding = WorkDaysMark.Winding(
                passes: passes, pass: 1, size: CGSize(width: 300, height: 132), inset: 4)
            let places = stride(from: 0.0, through: Double(passes), by: 1.0 / 64).map(winding.point(at:))
            let steps = zip(places, places.dropFirst()).map { abs($1.y - $0.y) }
            #expect(steps.allSatisfy { abs($0 - 124.0 / 64) < 1e-6 })
            #expect(zip(places, places.dropFirst()).allSatisfy { $1.x >= $0.x })
            #expect(places.first?.x == 4 && abs((places.last?.x ?? 0) - (passes == 1 ? 4 : 296)) < 1e-6)
        }

        @Test("Each part of the mark has one choice")
        func choices() async throws {
            let work = try #require(WorkDays(try await report(), try figures()))
            #expect(work.choices.count == work.thread.spans.count)
            #expect(Set(work.choices).count == work.choices.count)
        }

        @Test("Income with no earning basis on its date keeps the cost")
        func incomeWithoutBasis() async throws {
            let full = try await report()
            let known = try #require(WorkDays(full, try figures()))
            let report = report(full, parts: full.life.parts, incomeComplete: false)
            let work = try #require(WorkDays(report, try figures()))
            #expect(work.earned == nil && work.difference == nil && !work.isDeficit)
            #expect(work.spent.text == known.spent.text)
            #expect(work.thread.earned == nil)
        }

        @Test("Less income time than cost time is a deficit, also when the money has a surplus")
        func deficit() async throws {
            let full = try await report()
            let short = try income(ExactRational(ExactDecimal("8")), in: full)
            let work = try #require(WorkDays(short, try figures()))
            #expect(work.isDeficit && work.thread.left == 0 && work.thread.coveredDay == nil)
            #expect(abs(try #require(work.thread.earned) - 1) < 1e-5)
            #expect(work.thread.length == work.thread.spent)
            #expect(work.difference?.text.shown.hasPrefix("\u{2212}") == false)
            let money = try #require(full.difference?.value)
            #expect(work.differenceAmount == (money.isNegative ? full.difference : nil))
        }

        @Test("A difference under one minute has no row and no thread")
        func evenPeriod() async throws {
            let full = try await report()
            let known = try #require(NativeAnalyticsHours.of(full, try figures())?.expense)
            let even = try income(known.adding(ExactRational(ExactDecimal("0.01"))), in: full)
            let work = try #require(WorkDays(even, try figures()))
            #expect(work.difference == nil && !work.isDeficit)
            #expect(work.thread.left == 0 && work.earned != nil)
        }

        @Test("A category with more refunds than costs keeps the rows and makes the costs one part")
        func refundedCategory() async throws {
            let full = try await report()
            let known = try #require(WorkDays(full, try figures()))
            let least = try #require(
                known.parts.last { if case .category = $0.category.selectionKey { true } else { false } })
            guard case .category(let id) = least.category.selectionKey else { return }
            let other = known.parts.first { $0.category.selectionKey == .other }?.days ?? 0
            let refund = NativeLifeTimePart(
                kind: .refund, amount: ExactRational(ExactDecimal(integer: Int64((least.days + other) * 160) + 10)),
                currency: .eur, date: full.covered.start, category: id)
            let work = try #require(WorkDays(report(full, parts: full.life.parts + [refund]), try figures()))
            #expect(work.parts.count > 1 && !work.isSplit)
            #expect(work.thread.parts.count == 1 && work.choices.first == .cost(nil))
            #expect(work.thread.spent < known.thread.spent)
        }

        @Test("A category with a missing rate shows its time and no part of its amount")
        func incompleteCategory() async throws {
            let full = try await report()
            let categories = full.categories.map {
                NativeOverviewCategory(
                    categoryID: $0.categoryID, isOther: $0.isOther, name: $0.name, amount: $0.amount, share: nil,
                    percent: nil, compactPercent: nil, eventIDs: $0.eventIDs, complete: false, isEstimated: true)
            }
            let known = try #require(WorkDays(full, try figures()))
            #expect(!known.parts.isEmpty && known.parts.allSatisfy { $0.amount != nil })
            let partial = report(full, parts: full.life.parts, categories: categories)
            let work = try #require(WorkDays(partial, try figures()))
            #expect(work.parts.count == known.parts.count && work.parts.allSatisfy { $0.amount == nil })
        }

        @Test("The page shows work days in the money unit and nothing in hidden mode")
        func units() async throws {
            let report = try await report()
            let work = try #require(WorkDays(report, try figures()))
            for time in [work.spent, work.earned, work.difference].compactMap(\.self) {
                #expect(time.phrase.shown.contains("work day"), "\(time.phrase.shown)")
            }
            #expect(work.parts.allSatisfy { $0.time.spoken.contains("work day") || $0.time.spoken.contains("minute") })
            #expect(work.line == "One line: 1 work day")
            #expect(WorkDays(report, try figures(hidden: true)) == nil)
        }

        @Test("A period with no record has no pass that is a cost")
        func emptyPeriod() async throws {
            let report = try await report(monthsAgo: 48)
            let work = try #require(WorkDays(report, try figures()))
            #expect(work.parts.isEmpty && work.thread.spans.isEmpty && work.choices.isEmpty)
            #expect(work.earned == nil && work.difference == nil)
        }
    }
#endif
