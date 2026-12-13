import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetBarSegmentsTests {
    private let width = 300.0
    private let cap = 8.0
    private let gap = 2.0

    private func segments(limit: String, spent: String) throws -> NativeBudgetBarShares.Segments {
        try NativeBudgetPaceFixture().bar(limit: limit, expenses: [spent]).segments(width: width, cap: cap, gap: gap)
    }

    @Test func withinTheLimitTheFillIsTheSpentShareOfTheTrack() throws {
        let segments = try segments(limit: "250", spent: "243.10")
        #expect(abs(try #require(segments.limit) - 291.72) < 1e-6)
        #expect(segments.overflow == nil)
    }

    @Test func aFillShorterThanItsCapStaysHidden() throws {
        #expect(try segments(limit: "250", spent: "2").limit == nil)
        let empty = try NativeBudgetPaceFixture().bar(limit: "250", expenses: []).segments(
            width: width, cap: cap, gap: gap)
        #expect(empty.limit == nil)
        #expect(empty.overflow == nil)
    }

    @Test func overTheLimitTheTrackIsSplitByTheSpendingWithAGapBetweenTheParts() throws {
        let segments = try segments(limit: "120", spent: "168.40")
        #expect(abs(try #require(segments.limit) - 212.7767) < 1e-3)
        #expect(abs(try #require(segments.overflow) - 85.2233) < 1e-3)
    }

    @Test func anOverflowThatReachesItsCapIsDrawn() throws {
        let segments = try segments(limit: "250", spent: "258.50")
        #expect(abs(try #require(segments.overflow) - 8.8646) < 1e-3)
        #expect(abs(try #require(segments.limit) - 289.1354) < 1e-3)
    }

    @Test func anOverflowShorterThanItsCapStaysHiddenAndTheLimitKeepsTheTrack() throws {
        for spent in ["257", "251.25"] {
            let segments = try segments(limit: "250", spent: spent)
            #expect(segments.overflow == nil)
            #expect(segments.limit == width)
        }
    }

    @Test func aZeroLimitHasNoLimitPartAndTheOverflowTakesTheTrack() throws {
        let segments = try segments(limit: "0", spent: "10")
        #expect(segments.limit == nil)
        #expect(segments.overflow == width - gap / 2)
    }

    @Test func anInvalidTrackCannotProduceAnInfiniteOverflowFrame() throws {
        let bar = try NativeBudgetPaceFixture().bar(limit: "0", expenses: ["10"])
        for proposal in [Double.infinity, .nan, -1, 0] {
            let marks = bar.segments(width: proposal, cap: cap, gap: gap)
            #expect(marks.limit == nil)
            #expect(marks.overflow == nil)
        }
    }

    @Test func aMissingLimitOrCalculationHasNoParts() throws {
        let fixture = try NativeBudgetPaceFixture()
        let incomplete = try fixture.bar(limit: nil, expenses: ["10"]).segments(width: width, cap: cap, gap: gap)
        #expect(incomplete.limit == nil)
        #expect(incomplete.overflow == nil)
        let plan = try fixture.plan(limit: "250")
        let unavailable = NativeBudgetBarShares.make(
            plan: plan, calculation: nil, catalog: try fixture.read(plan, []).ledger.catalog
        )
        .segments(width: width, cap: cap, gap: gap)
        #expect(unavailable.limit == nil)
        #expect(unavailable.overflow == nil)
    }
}
