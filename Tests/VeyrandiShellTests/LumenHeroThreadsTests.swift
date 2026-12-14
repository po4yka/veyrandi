#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    @testable import VeyrandiUI

    struct LumenHeroThreadsTests {
        @Test func differenceIsItsPartOfTheLargerTotal() {
            #expect(LumenHeroThreads.lit(income: 3410, spending: 1378.22) == 14)
            #expect(LumenHeroThreads.lit(income: 2900, spending: 3312.80) == 3)
        }

        @MainActor @Test func lifeTimeCurrentUsesHoursForSidesAndCategoryWeights() async throws {
            let snapshot = try await SeededOverview.snapshot()
            let hours = try ExactRational(ExactDecimal("10"))
            let category = try #require(snapshot.categories.first)
            var weights = Dictionary(
                uniqueKeysWithValues: snapshot.categories.map { ($0.categoryID, ExactRational.zero) })
            weights[category.categoryID] = hours
            let pay = try Money("20", currency: .eur)
            let basis = try #require(NativeLifeTime(settings: .init(payPerHour: pay), jobs: [], rates: nil))
            let figures = FigureRenderer(
                selected: true, lifeTime: basis, hidden: false, locale: .init(identifier: "en_US"))
            let twice = try hours.adding(hours)
            let times = try #require(
                figures.times([
                    FigureEntry(hours: twice, money: twice, as: .level, estimated: false),
                    FigureEntry(hours: hours, money: hours, as: .level, estimated: false),
                    FigureEntry(hours: hours, money: hours, as: .change, estimated: false),
                ]))
            let life = DifferenceTotals.Life(
                income: times[0], expense: times[1], difference: times[2], categoryHours: weights)
            let flow = try #require(NativeOverviewHero.flow(of: snapshot, hidden: false, life: life))
            #expect(flow.pace == 0.5)
            #expect(flow.litThreads == 12)
            #expect(flow.spent.first?.fraction == 1)
            #expect(NativeOverviewHero.flow(of: snapshot, hidden: true, life: life) == nil)
        }

        @Test func smallDifferenceKeepsOneThread() {
            #expect(LumenHeroThreads.lit(income: 2900, spending: 2899) == 1)
            #expect(LumenHeroThreads.lit(income: 2899, spending: 2900) == 1)
        }

        @Test func moneyThatWentOutKeepsOneThread() {
            #expect(LumenHeroThreads.lit(income: 1000, spending: 1) == 23)
            #expect(LumenHeroThreads.lit(income: 1000, spending: 0) == 24)
        }

        @Test func noDifferenceHasNoLight() {
            #expect(LumenHeroThreads.lit(income: 500, spending: 500) == 0)
            #expect(LumenHeroThreads.lit(income: 0, spending: 0) == 0)
        }

        @Test func categoriesSplitTheThreadsByShare() {
            #expect(LumenHeroThreads.split([0.5, 0.3, 0.2], into: 10) == [5, 3, 2])
            #expect(LumenHeroThreads.split([0.546, 0.2, 0.12, 0.08, 0.054], into: 10) == [5, 2, 1, 1, 1])
            #expect(LumenHeroThreads.split([0.6, 0.4], into: 1) == [1, 0])
        }

        @Test func noShareAndNoThreadGiveNoCategoryThread() {
            #expect(LumenHeroThreads.split([0, 0], into: 3) == [0, 0])
            #expect(LumenHeroThreads.split([0.7, 0.3], into: 0) == [0, 0])
            #expect(LumenHeroThreads.split([], into: 5).isEmpty)
        }

        @Test func valueThatIsNotANumberCountsAsZero() {
            #expect(LumenHeroThreads.split([.nan, 0.5], into: 10) == [0, 10])
            #expect(LumenHeroThreads.split([.infinity, 0.5], into: 10) == [0, 0])
            #expect(LumenHeroThreads.speed(pace: .nan) == 0.55)
        }

        @Test func moreSpendingIsAFasterFlow() {
            #expect(LumenHeroThreads.speed(pace: 0) == 0.55)
            #expect(abs(LumenHeroThreads.speed(pace: 1) - 1.45) < 1e-9)
            #expect(abs(LumenHeroThreads.speed(pace: 5) - 1.9) < 1e-9)
            #expect(LumenHeroThreads.split([0.5, 0.5], into: 1) == [1, 0])
        }
    }
#endif
