import Testing
import VeyrandiCore

@Suite struct WarrantyReviewTests {
    private struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let cutoffOffset: Int
        let hasExpiry: Bool
        let inactive: Bool
        let status: WarrantyDateStatus
        let days: Int?
        var testDescription: String { name }
    }

    // Coverage starts on day 0 and expires on day 10, inclusive.
    private static let cases: [Case] = [
        .init(
            name: "day before start", cutoffOffset: -1, hasExpiry: true, inactive: false, status: .notStarted, days: nil
        ),
        .init(name: "start day", cutoffOffset: 0, hasExpiry: true, inactive: false, status: .inDateRange, days: 10),
        .init(
            name: "day before expiry", cutoffOffset: 9, hasExpiry: true, inactive: false, status: .inDateRange, days: 1),
        .init(name: "expiry day", cutoffOffset: 10, hasExpiry: true, inactive: false, status: .inDateRange, days: 0),
        .init(
            name: "day after expiry", cutoffOffset: 11, hasExpiry: true, inactive: false, status: .expired, days: nil),
        .init(
            name: "long after expiry", cutoffOffset: 400, hasExpiry: true, inactive: false, status: .expired, days: nil),
        .init(name: "open ended", cutoffOffset: 400, hasExpiry: false, inactive: false, status: .openEnded, days: nil),
        .init(name: "inactive record", cutoffOffset: 5, hasExpiry: true, inactive: true, status: .inactive, days: nil),
    ]

    // F493, F809
    @Test(arguments: cases) private func statusAndDaysFollowTheCutoff(_ item: Case) throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let metadata =
            item.inactive
            ? try RecordMetadata(
                spaceID: space, createdAt: base.metadata.createdAt, state: .trashed(removedAt: base.metadata.createdAt))
            : base.metadata
        let owned = try OwnedItem(metadata: base.metadata, definition: .init(name: "Synthetic item"))
        let terms = try WarrantyTerms(
            metadata: metadata, item: .init(spaceID: space, id: owned.id),
            coverage: .init(
                starts: base.day, expires: item.hasExpiry ? base.day.adding(days: 10) : nil, conditions: "User terms"))
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: item.cutoffOffset), reportingCurrency: .usd)
        let result = try LifeCalculationEngine.warranty(
            context: context, item: owned, terms: terms, currentReadBasis: base.basis)
        #expect(result.value?.status == item.status)
        #expect(result.value?.daysRemaining == item.days)
    }
}
