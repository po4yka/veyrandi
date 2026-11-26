import Testing
import VeyrandiCore

struct SubscriptionDiscoveryTrackingTests {
    private static func monthly() throws -> SubscriptionDiscoveryScenario {
        var scenario = try SubscriptionDiscoveryScenario()
        for month in 1...4 { try scenario.charge("9.99", 2026, month, 5) }
        return scenario
    }

    @Test func chargesLinkedToATrackedSubscriptionGiveNoCandidate() throws {
        let scenario = try Self.monthly()
        #expect(try scenario.evaluate().count == 1)
        let tracked = try scenario.parts.map { try scenario.link($0) }
        #expect(try scenario.evaluate(tracked: tracked).isEmpty)
    }

    @Test func onlyTheLinkedChargesLeaveTheCandidate() throws {
        let scenario = try Self.monthly()
        let tracked = [try scenario.link(scenario.parts[0])]
        let candidate = try #require(try scenario.evaluate(tracked: tracked).first)
        #expect(candidate.charges == Set(scenario.parts.dropFirst().map(\.id)))
        #expect(candidate.pattern.cadence == .months(1))
    }

    @Test func aTrashedLinkDoesNotHideACharge() throws {
        let scenario = try Self.monthly()
        let tracked = try scenario.parts.map { try scenario.link($0, trashed: true) }
        #expect(try scenario.evaluate(tracked: tracked).count == 1)
    }

    @Test func aLinkOfAnotherSpaceThrows() throws {
        let scenario = try Self.monthly()
        let space = SpaceID()
        let metadata = try RecordMetadata(spaceID: space, createdAt: scenario.finance.metadata.createdAt)
        let foreign = try SubscriptionActualLink(
            metadata: metadata, subscription: .init(spaceID: space, id: EntityID<Subscription>()),
            actual: .init(spaceID: space, id: scenario.parts[0].id), share: scenario.parts[0].amount)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scenario.evaluate(tracked: [foreign])
        }
    }
}
