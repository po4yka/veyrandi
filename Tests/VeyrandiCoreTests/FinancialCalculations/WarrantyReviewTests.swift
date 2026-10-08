import Testing
import VeyrandiCore

@Suite struct WarrantyReviewTests {
    private struct Case: Sendable, CustomTestStringConvertible {
        let name: String
        let cutoff: Int
        let expires: Bool
        let inactive: Bool
        let status: WarrantyDateStatus
        let days: Int?
        var testDescription: String { name }
    }

    // Coverage starts on day 0 and expires on day 10, inclusive.
    private static let cases: [Case] = [
        .init(
            name: "day before start", cutoff: -1, expires: true, inactive: false, status: .notStarted, days: nil
        ),
        .init(name: "start day", cutoff: 0, expires: true, inactive: false, status: .inDateRange, days: 10),
        .init(
            name: "day before expiry", cutoff: 9, expires: true, inactive: false, status: .inDateRange, days: 1),
        .init(name: "expiry day", cutoff: 10, expires: true, inactive: false, status: .inDateRange, days: 0),
        .init(
            name: "day after expiry", cutoff: 11, expires: true, inactive: false, status: .expired, days: nil),
        .init(
            name: "long after expiry", cutoff: 400, expires: true, inactive: false, status: .expired, days: nil),
        .init(name: "open ended", cutoff: 400, expires: false, inactive: false, status: .openEnded, days: nil),
        .init(name: "inactive record", cutoff: 5, expires: true, inactive: true, status: .inactive, days: nil),
    ]

    // F493, F809
    @Test(arguments: cases) private func statusAndDaysFollowTheCutoff(_ item: Case) throws {
        let base = try FinancialEngineFixture()
        let space = base.metadata.spaceID
        let metadata =
            item.inactive
            ? try RecordMetadata.fixture(
                spaceID: space, createdAt: base.metadata.createdAt, state: .trashed(removedAt: base.metadata.createdAt))
            : base.metadata
        let owned = try OwnedItem(metadata: base.metadata, definition: .init(name: "Synthetic item"))
        let terms = try WarrantyTerms(
            metadata: metadata, item: .init(spaceID: space, id: owned.id),
            coverage: .init(
                starts: base.day, expires: item.expires ? base.day.adding(days: 10) : nil, conditions: "User terms"))
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: item.cutoff), reportingCurrency: .usd)
        let result = try LifeCalculationEngine.warranty(
            context: context, item: owned, terms: terms, currentReadBasis: base.basis)
        #expect(result.value?.status == item.status)
        #expect(result.value?.daysRemaining == item.days)
    }
}
