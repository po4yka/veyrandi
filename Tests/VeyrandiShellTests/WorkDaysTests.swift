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
            let report = NativeAnalyticsReport(
                covered: full.covered, income: full.income, expense: full.expense, difference: full.difference,
                categories: full.categories, accounts: full.accounts, rows: full.rows, days: full.days,
                averageDailySpending: full.averageDailySpending, incomeEvents: full.incomeEvents,
                rowsAreDays: full.rowsAreDays, comparison: full.comparison, estimate: full.estimate, gaps: full.gaps,
                missingRateRows: full.missingRateRows,
                life: .init(parts: full.life.parts, incomeComplete: false, expenseComplete: true),
                holdsImported: full.holdsImported)
            let work = try #require(WorkDays(report, try figures()))
            #expect(work.earned == nil && work.difference == nil && !work.isDeficit)
            #expect(work.spent.shown == known.spent.shown)
            #expect(work.thread.earned == nil)
        }

        @Test("The page shows time in the money unit and nothing in hidden mode")
        func units() async throws {
            let report = try await report()
            #expect(WorkDays(report, try figures())?.spent.shown.isEmpty == false)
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
