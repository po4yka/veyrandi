import Testing
import VeyrandiApplication
import VeyrandiCore

/// The widths of the parts of a budget bar in a 300 pt track with the 8 pt cap of the round ends and the 2 pt gap:
/// the part up to the limit, then (over a limit) a gap and the overflow at the trailing end. Each part takes half
/// of the gap, and a part shorter than the cap stays hidden (DESIGN.md section 5; spec, Budget bar). The widths are
/// calculated by hand from the amounts of the test.
struct NativeBudgetBarSegmentsTests {
    private let width = 300.0
    private let cap = 8.0
    private let gap = 2.0

    private func segments(limit: String, spent: String) throws -> NativeBudgetBarShares.Segments {
        try NativeBudgetPaceFixture().bar(limit: limit, expenses: [spent]).segments(width: width, cap: cap, gap: gap)
    }

    /// 243.10 of 250.00 fills 0.9724 of the track: 300 x 0.9724 = 291.72.
    @Test func withinTheLimitTheFillIsTheSpentShareOfTheTrack() throws {
        let segments = try segments(limit: "250", spent: "243.10")
        #expect(abs(try #require(segments.limit) - 291.72) < 1e-6)
        #expect(segments.overflow == nil)
    }

    /// 2.00 of 250.00 fills 0.008: 300 x 0.008 = 2.4 pt, shorter than the cap. Nothing spent fills nothing.
    @Test func aFillShorterThanItsCapStaysHidden() throws {
        #expect(try segments(limit: "250", spent: "2").limit == nil)
        let empty = try NativeBudgetPaceFixture().bar(limit: "250", expenses: []).segments(
            width: width, cap: cap, gap: gap)
        #expect(empty.limit == nil)
        #expect(empty.overflow == nil)
    }

    /// 168.40 of 120.00: the whole track stands for the spending. The limit takes 120.00 / 168.40 of 300 pt, which is
    /// 213.7767 pt, and the overflow 48.40 / 168.40, which is 86.2233 pt. Each loses 1 pt for the 2 pt gap.
    @Test func overTheLimitTheTrackIsSplitByTheSpendingWithAGapBetweenTheParts() throws {
        let segments = try segments(limit: "120", spent: "168.40")
        #expect(abs(try #require(segments.limit) - 212.7767) < 1e-3)
        #expect(abs(try #require(segments.overflow) - 85.2233) < 1e-3)
    }

    /// 258.50 of 250.00: the overflow is 8.50 / 258.50 of 300 pt = 9.8646 pt, 8.8646 pt after its half gap, which
    /// reaches the 8 pt cap. The limit part is 300 x 250.00 / 258.50 = 290.1354 pt, 289.1354 pt after its half gap.
    @Test func anOverflowThatReachesItsCapIsDrawn() throws {
        let segments = try segments(limit: "250", spent: "258.50")
        #expect(abs(try #require(segments.overflow) - 8.8646) < 1e-3)
        #expect(abs(try #require(segments.limit) - 289.1354) < 1e-3)
    }

    /// 257.00 of 250.00: the overflow is 7.00 / 257.00 of 300 pt = 8.1712 pt, 7.1712 pt after its half gap, which is
    /// shorter than the 8 pt cap, so it stays hidden and the limit part keeps the whole track. 251.25 of 250.00 is
    /// 0.5 percent over and hidden as well.
    @Test func anOverflowShorterThanItsCapStaysHiddenAndTheLimitKeepsTheTrack() throws {
        for spent in ["257", "251.25"] {
            let segments = try segments(limit: "250", spent: spent)
            #expect(segments.overflow == nil)
            #expect(segments.limit == width)
        }
    }

    /// Spending against a zero limit is all overflow: the whole track less the half gap, and no limit part.
    @Test func aZeroLimitHasNoLimitPartAndTheOverflowTakesTheTrack() throws {
        let segments = try segments(limit: "0", spent: "10")
        #expect(segments.limit == nil)
        #expect(segments.overflow == width - gap / 2)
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
