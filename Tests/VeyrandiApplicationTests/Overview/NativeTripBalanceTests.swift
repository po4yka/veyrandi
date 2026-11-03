import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeTripBalanceTests {
    private let fixture: NativeEntryFixture

    init() throws { fixture = try NativeEntryFixture() }

    private func expense(_ amount: String) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money(amount, currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let move = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit,
            amount: Money("-" + amount, currency: .eur))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [move]))
    }

    private func trip(
        _ events: [LedgerEvent], payers: [Int], settlements: [NativeTripSettlement] = []
    ) throws -> NativeOverviewTrip {
        let sharing = try NativeTripSharing(
            members: ["You", "Ana", "Giorgi"],
            payers: Dictionary(uniqueKeysWithValues: zip(events.map { $0.id.rawValue }, payers)),
            settlements: settlements)
        return try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic shared trip", kind: .trip, dates: .init(start: fixture.day, end: fixture.day),
                budget: Money("500", currency: .eur)),
            linkedEventIDs: Set(events.map { $0.id.rawValue }), extras: .init(sharing: sharing))
    }

    private func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(fixture.command("expenses", events.map { .event($0) }), at: fixture.instant).book
        return book
    }

    @Test func unevenPaymentsSplitEquallyWithRemainderCentsToFirstMembers() throws {
        let events = [try expense("100"), try expense("20.01")]
        let ledger = try book(events)
        let balances = try NativeTripBalance.balances(try trip(events, payers: [0, 1]), ledger: ledger)
        let eur = try #require(balances.first)
        #expect(balances.count == 1)
        #expect(eur.paid.map(\.amount) == [try ExactDecimal("100"), try ExactDecimal("20.01"), .zero])
        // 100 → 33.34 + 33.33 + 33.33; 20.01 → 6.67 × 3. The shares add up to the total.
        #expect(eur.share.map(\.amount) == [try ExactDecimal("40.01"), try ExactDecimal("40"), try ExactDecimal("40")])
        let net = [try ExactDecimal("59.99"), try ExactDecimal("-19.99"), try ExactDecimal("-40")]
        #expect(eur.net.map(\.amount) == net)
        #expect(eur.transfers.count == 2)
        #expect(eur.transfers.allSatisfy { $0.recipient == 0 })
        #expect(Set(eur.transfers.map(\.amount.amount)) == [try ExactDecimal("40"), try ExactDecimal("19.99")])
    }

    @Test func confirmedSettlementClearsTheBalanceAndWritesNoTransaction() throws {
        let events = [try expense("90")]
        let ledger = try book(events)
        let open = try NativeTripBalance.balances(try trip(events, payers: [2]), ledger: ledger)
        let transfers = try #require(open.first?.transfers)
        let settled = try trip(events, payers: [2], settlements: [.init(day: fixture.day, transfers: transfers)])
        let after = try NativeTripBalance.balances(settled, ledger: ledger)
        #expect(after.first?.isSettled == true)
        #expect(after.first?.net.allSatisfy(\.isZero) == true)
        #expect(ledger.events.count == 1)
    }

    @Test func soloTripHasNoBalanceAndInvalidSharingIsRejected() throws {
        let events = [try expense("10")]
        let solo = try NativeOverviewTrip(
            definition: try trip(events, payers: [0]).definition, linkedEventIDs: [events[0].id.rawValue])
        #expect(try NativeTripBalance.balances(solo, ledger: book(events)).isEmpty)
        #expect(throws: DomainValidationError.self) { try NativeTripSharing(members: ["You", "you"]) }
        #expect(throws: DomainValidationError.self) {
            try NativeTripSharing(members: ["You", "Ana"], payers: [UUID(): 2])
        }
    }

    @Test func unlinkingARecordDropsItsPayer() throws {
        let events = [try expense("10"), try expense("20")]
        let shared = try trip(events, payers: [1, 2])
        let changed = try shared.with(linkedEventIDs: [events[0].id.rawValue])
        #expect(changed.extras.sharing.payers == [events[0].id.rawValue: 1])
        #expect(changed.extras.sharing.members == ["You", "Ana", "Giorgi"])
    }
}
