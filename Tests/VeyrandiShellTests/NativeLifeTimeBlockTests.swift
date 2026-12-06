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
            #expect(NativeBudgetPaceText.status(try hours("30"), figures: renderer)?.shown == "30 h left")
            #expect(NativeBudgetPaceText.status(try hours("-8"), figures: renderer)?.shown == "Over 8 h")
            #expect(NativeBudgetPaceText.status(nil, figures: renderer) == nil)
            let money = FigureRenderer(selected: false, lifeTime: try flat(), hidden: false, locale: english)
            #expect(NativeBudgetPaceText.status(try hours("30"), figures: money) == nil)
        }

        @Test("A week whose only record is a refund keeps its minus in time")
        func negativeWeek() throws {
            let time = try flat()
            let week = try #require(
                NativeOverviewTile.weekTimes(
                    time.flow([try part(.refund, "120", day: 8)]), time.flow([]), change: try hours("-120"),
                    figures: figures(time)))
            #expect(week.total.shown == "\u{2212}6 h")
            #expect(week.change?.hours == (try hours("-6")))
        }

        @Test("A week change whose sign differs in time shows money")
        func weekChangeFollowsMoney() throws {
            let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
            let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
            let job = NativeJob(
                name: "Cafe", currency: .eur,
                terms: [
                    NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                    NativeJobTerms(starts: try september(5), definition: high),
                ], createdAt: Date(timeIntervalSince1970: 1_790_208_000))
            let time = try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
            let week = NativeOverviewTile.weekTimes(
                time.flow([try part(.expense, "120", day: 8)]), time.flow([try part(.expense, "100", day: 1)]),
                change: try hours("20"), figures: figures(time))
            #expect(week == nil)
        }

        @Test("The budget sentence names a time limit as a whole phrase")
        func limitPhrase() throws {
            let twenty = try NativeLifeTimeValue(hours: hours("20"))
            let sixty = try NativeLifeTimeValue(hours: hours("60"))
            #expect(Localizer(locale: english).lifeTimeLimit(twenty) == "20-hour")
            #expect(Localizer(locale: english).lifeTimeLimit(sixty) == "2.5-day")
            #expect(Localizer(locale: russian).lifeTimeLimit(twenty) == "20 часов")
            #expect(Localizer(locale: russian).lifeTimeLimit(sixty) == "2,5 дня")
        }
    }
#endif
