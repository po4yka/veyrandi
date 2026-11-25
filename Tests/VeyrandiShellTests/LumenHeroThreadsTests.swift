#if os(iOS)
    import Testing
    @testable import VeyrandiUI

    struct LumenHeroThreadsTests {
        @Test func differenceIsItsPartOfTheLargerTotal() {
            #expect(LumenHeroThreads.lit(income: 3410, spending: 1378.22) == 14)
            #expect(LumenHeroThreads.lit(income: 2900, spending: 3312.80) == 3)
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
