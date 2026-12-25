#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @MainActor
    @Suite("Categories report model")
    struct NativeCategoriesModelTests {
        private let english = Locale(identifier: "en_US")

        private func model(
            time: Bool = false, range: NativeAnalyticsRange = .month, on date: FinancialDate? = nil,
            converts: Bool = true
        ) async throws -> NativeCategoriesModel {
            let (read, dataset) = try await SeededOverview.seeded()
            let rates = converts ? try dataset.manualRates().map(\.basis) : []
            let today = date ?? dataset.referenceDate
            let report = try NativeAnalyticsProjection.calculate(
                .init(
                    read: read, scope: .init(range: range, containing: today, firstWeekday: 1), today: today,
                    reportingCurrency: dataset.reportingCurrency, rates: rates))
            let lifeTime = try #require(
                NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: rates))
            return NativeCategoriesModel(
                report: report,
                figures: FigureRenderer(selected: time, lifeTime: lifeTime, hidden: false, locale: english))
        }

        private func sum(_ values: [ExactQuantity?]) throws -> ExactRational {
            try values.reduce(.zero) { try $0.adding(#require($1).value) }
        }

        @Test("The rows add up to the total and to its change on each day", arguments: [nil, 0, 5, 12])
        func rows(day: Int?) async throws {
            let model = try await model()
            let sheet = try #require(model.sheet(through: day))
            #expect(sheet.rows.count == model.rows.count)
            #expect(try sum(sheet.rows.map(\.standing.current.amount)) == sheet.total.standing.current.amount?.value)
            #expect(try sum(sheet.rows.map(\.standing.change)) == sheet.total.standing.change?.value)
            #expect(try sum(sheet.groups.map(\.standing.current.amount)) == sheet.total.standing.current.amount?.value)
        }

        @Test("One unit holds for all figures of a day, for a decrease and for an increase")
        func oneUnit() async throws {
            let model = try await model(time: true)
            let full = try #require(model.sheet())
            #expect(full.total.time != nil)
            #expect(full.rows.contains { $0.standing.change?.value.isNegative == true })
            for day in [nil] + (0...model.lastDay).map(Optional.some) {
                let sheet = try #require(model.sheet(through: day))
                let inTime = sheet.total.time != nil
                for figure in [sheet.total] + sheet.groups + sheet.rows {
                    #expect((figure.time != nil) == inTime)
                    #expect((figure.change != nil) == (inTime && figure.standing.change != nil))
                }
            }
        }

        @Test("The report names the category with the largest change, also when it is a decrease")
        func largestChange() async throws {
            for time in [false, true] {
                let model = try await model(time: time)
                let sheet = try #require(model.sheet())
                let index = try #require(sheet.largest)
                #expect(model.rows[index].displayName(english) == "Travel")
                #expect(sheet.rows[index].standing.change?.value.isNegative == true)
                let text = try #require(NativeCategoriesText.largest(sheet, of: model.rows, locale: english)?.shown)
                #expect(text.hasPrefix("Largest change: Travel") && text.contains("€") == !time)
            }
            #expect(try await model(converts: false).sheet()?.largest == nil)
        }

        @Test("A period with no spending keeps the rows and the change of the earlier period")
        func quietPeriod() async throws {
            let model = try await model(on: FinancialDate(year: 2026, month: 10, day: 12))
            let sheet = try #require(model.sheet())
            #expect(model.categories.isEmpty && !model.rows.isEmpty)
            #expect(model.cloth == nil)
            #expect(sheet.total.standing.current.amount?.value.isZero == true)
            #expect(sheet.total.standing.change?.value.isNegative == true)
            #expect(try sum(sheet.rows.map(\.standing.change)) == sheet.total.standing.change?.value)
        }

        @Test("A missing rate leaves the rows, with no mark, no percent, and no amount of change")
        func missingRate() async throws {
            let model = try await model(converts: false)
            let sheet = try #require(model.sheet())
            let missing = try #require(sheet.total.standing.missingRates.first)
            #expect(model.cloth == nil && sheet.rows.count == model.rows.count && !sheet.rows.isEmpty)
            #expect(sheet.percents.allSatisfy { $0 == nil })
            #expect(sheet.total.standing.change == nil)
            let shown = try #require(NativeCategoriesText.comparison(sheet.total, locale: english)?.shown)
            #expect(shown.contains(missing.code) && !shown.contains("€"))
        }

        @Test("The end moves one day at a time and stops at the two ends of the period")
        func steps() async throws {
            let model = try await model()
            #expect(model.day(nil, movedBy: 1) == nil)
            #expect(model.day(nil, movedBy: -1) == model.lastDay - 1)
            #expect(model.day(model.lastDay - 1, movedBy: 1) == nil)
            #expect(model.day(0, movedBy: -1) == 0)
        }

        @Test("The mark and the day lines cover the counted days, from the first record of a long period")
        func shownDays() async throws {
            let month = try await model()
            #expect(month.firstDay == 0 && month.shown == month.timeline.current.period)
            #expect(month.daily(month.categories[0]).count == month.lastDay + 1)
            let year = try await model(range: .year)
            let first = try #require(year.timeline.current.trails.compactMap(\.days.first?.date).min())
            #expect(year.shown == (try FinancialDateRange(start: first, end: year.timeline.current.period.end)))
            #expect(year.daily(year.categories[0]).count == year.lastDay - year.firstDay + 1)
            #expect(year.day(year.firstDay, movedBy: -1) == year.firstDay)
        }

        @Test("The totals of all days have one unit")
        func totals() async throws {
            for time in [false, true] {
                let model = try await model(time: time)
                let totals = model.totals(through: Array(0...model.lastDay))
                #expect(totals.count == model.lastDay + 1)
                #expect(Set(totals.map { $0.time == nil }).count == 1)
            }
        }

        @Test("The percents of a day add up to 100")
        func percents() async throws {
            for time in [false, true] {
                let sheet = try #require(try await model(time: time).sheet(through: 12))
                let total = try sheet.percents.reduce(ExactDecimal.zero) { try $0.adding(#require($1)) }
                #expect(total == (try ExactDecimal("100")))
            }
        }

        @Test("The sentence names the change without a sign, in the unit of the figures")
        func sentence() async throws {
            let money = try #require(try await model().sheet()?.total)
            let shown = try #require(NativeCategoriesText.comparison(money, locale: english)?.shown)
            #expect(shown.contains("less than in"))
            #expect(shown.contains("€") && !shown.contains("2026") && !shown.contains("\u{2212}"))
            let russian = NativeCategoriesText.comparison(money, locale: Locale(identifier: "ru_RU"))?.shown
            #expect(russian?.contains("меньше, чем за") == true)
            let time = try #require(try await model(time: true).sheet()?.total)
            let hours = try #require(NativeCategoriesText.comparison(time, locale: english)?.shown)
            #expect(hours.contains("less than in") && !hours.contains("€") && !hours.contains("\u{2212}"))
        }
    }
#endif
