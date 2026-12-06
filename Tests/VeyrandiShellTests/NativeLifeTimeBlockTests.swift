#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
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
            let left = NativeBudgetPaceText.status(try hours("30"), estimated: false, figures: renderer)
            #expect(left?.shown == "30 h left")
            let over = NativeBudgetPaceText.status(try hours("-8"), estimated: false, figures: renderer)
            #expect(over?.shown == "Over 8 h")
            #expect(NativeBudgetPaceText.status(nil, estimated: false, figures: renderer) == nil)
            let estimated = NativeBudgetPaceText.status(try hours("30"), estimated: true, figures: renderer)
            #expect(estimated?.shown == "\u{2248}\u{00A0}30 h left")
            #expect(estimated?.spoken.hasPrefix("About ") == true)
            let money = FigureRenderer(selected: false, lifeTime: try flat(), hidden: false, locale: english)
            #expect(NativeBudgetPaceText.status(try hours("30"), estimated: false, figures: money) == nil)
        }

        @Test("A week whose only record is a refund keeps its minus in time")
        func negativeWeek() throws {
            let time = try flat()
            let week = try #require(
                NativeOverviewTile.weekTimes(
                    time.flow([try part(.refund, "120", day: 8)]), time.flow([]), total: try hours("-120"),
                    change: try hours("-120"), figures: figures(time)))
            #expect(week.total.shown == "\u{2212}6 h")
            #expect(week.change?.hours == (try hours("-6")))
        }

        private func raised() throws -> NativeLifeTime {
            let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
            let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
            let job = NativeJob(
                name: "Cafe", currency: .eur,
                terms: [
                    NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                    NativeJobTerms(starts: try september(5), definition: high),
                ], createdAt: Date(timeIntervalSince1970: 1_790_208_000))
            return try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
        }

        @Test("A week change whose sign differs in time shows money")
        func weekChangeFollowsMoney() throws {
            let time = try raised()
            let week = NativeOverviewTile.weekTimes(
                time.flow([try part(.expense, "120", day: 8)]), time.flow([try part(.expense, "100", day: 1)]),
                total: try hours("120"), change: try hours("20"), figures: figures(time))
            #expect(week == nil)
        }

        @Test("A week net whose sign differs in time shows money")
        func weekNetFollowsMoney() throws {
            let time = try raised()
            let parts = [try part(.expense, "100", day: 1), try part(.refund, "110", day: 8)]
            #expect(time.flow(parts).expense?.isNegative == false)
            let week = NativeOverviewTile.weekTimes(
                time.flow(parts), time.flow([]), total: try hours("-10"), change: nil, figures: figures(time))
            #expect(week == nil)
        }

        @Test("A cash flow block whose difference has another sign in time shows money")
        func cashFlowFollowsMoney() throws {
            let time = try raised()
            let parts = [try part(.expense, "990", day: 2), try part(.income, "1000", day: 20)]
            let hours = NativeAnalyticsHours(parts, incomeComplete: true, expenseComplete: true, basis: time)
            #expect(hours.difference == (try self.hours("-49")))
            let money = { (value: String) in ExactQuantity(value: try self.hours(value), unit: .money(.eur)) }
            #expect(hours.texts(figures(time), money: (try money("1000"), try money("990"), try money("10"))) == nil)
            let agreeing = try #require(
                hours.texts(figures(time), money: (try money("1000"), try money("1100"), try money("-100"))))
            #expect(agreeing[2].shown == "\u{2212}2 d")
        }

        @Test("The budget sentence names a time limit as a whole phrase")
        func limitPhrase() throws {
            let twenty = try NativeLifeTimeValue(hours: hours("20"))
            let sixty = try NativeLifeTimeValue(hours: hours("60"))
            #expect(Localizer(locale: english).lifeTimeLimit(twenty) == "20\u{2011}hour")
            #expect(Localizer(locale: english).lifeTimeLimit(sixty) == "2.5\u{2011}day")
            #expect(Localizer(locale: russian).lifeTimeLimit(twenty) == "20 часов")
            #expect(Localizer(locale: russian).lifeTimeLimit(sixty) == "2,5 дня")
        }
    }
#endif
