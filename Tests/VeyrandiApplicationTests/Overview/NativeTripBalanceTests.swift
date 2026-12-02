import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeTripBalanceTests {
    private let fixture: NativeEntryFixture

    init() throws { fixture = try NativeEntryFixture() }

    private func expense(
        _ amount: String, purpose: ComponentPurpose = .expense, daysLater: Int = 0, excluded: Bool = false
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: Money(amount, currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let move = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit,
            amount: Money(purpose == .retainedDeposit ? "0" : "-" + amount, currency: .eur))
        return try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: fixture.day.adding(days: daysLater), recordedAt: fixture.instant),
            content: .init(
                components: [component], movements: [move], annotations: .init(excludedFromReports: excluded)))
    }

    @Test func balanceCountsTheRecordsOfTheSpentFigure() throws {
        let events = [
            try expense("90"), try expense("30", purpose: .retainedDeposit), try expense("60", daysLater: 1),
            try expense("40", excluded: true),
        ]
        let ledger = try book(events)
        let shared = try trip(events, payers: [0, 0, 0, 0])
        let eur = try #require(try NativeTripBalance.balances(shared, ledger: ledger, today: fixture.day).first)
        #expect(eur.paid.map(\.amount) == [try ExactDecimal("120"), .zero, .zero])
        let read = try fixture.read(ledger)
        let spent = try NativeOverviewTripProjection.calculate(trip: shared, read: read, today: fixture.day).spent
        #expect(spent?.money == (try Money("120", currency: .eur)))
    }

    @Test func aRecordAmountBelowTheMinorUnitIsRefusedBeforeASplit() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        #expect(throws: DomainValidationError.self) {
            try EventComponent(metadata: metadata, purpose: .expense, amount: Money("10.005", currency: .eur))
        }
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
        let balances = try NativeTripBalance.balances(
            try trip(events, payers: [0, 1]), ledger: ledger, today: fixture.day)
        let eur = try #require(balances.first)
        #expect(balances.count == 1)
        #expect(eur.paid.map(\.amount) == [try ExactDecimal("100"), try ExactDecimal("20.01"), .zero])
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
        let open = try NativeTripBalance.balances(try trip(events, payers: [2]), ledger: ledger, today: fixture.day)
        let transfers = try #require(open.first?.transfers)
        let settled = try trip(events, payers: [2], settlements: [.init(day: fixture.day, transfers: transfers)])
        let after = try NativeTripBalance.balances(settled, ledger: ledger, today: fixture.day)
        #expect(after.first?.isSettled == true)
        #expect(after.first?.net.allSatisfy(\.isZero) == true)
        #expect(ledger.events.count == 1)
    }

    @Test func settlementsFirstAffectBalancesOnTheirFinancialDay() throws {
        let event = try expense("90")
        let ledger = try book([event])
        let tomorrow = try fixture.day.adding(days: 1)
        let open = try NativeTripBalance.balances(trip([event], payers: [0]), ledger: ledger, today: fixture.day)
        let transfers = try #require(open.first?.transfers)
        let foreign = try NativeTripTransfer(from: 1, recipient: 0, amount: Money("2", currency: .usd))
        let trip = try trip([event], payers: [0], settlements: [.init(day: tomorrow, transfers: transfers + [foreign])])
        #expect(try NativeTripBalance.balances(trip, ledger: ledger, today: fixture.day) == open)
        let after = try NativeTripBalance.balances(trip, ledger: ledger, today: tomorrow)
        #expect(after.first { $0.currency == .eur }?.isSettled == true)
        #expect(after.first { $0.currency == .usd }?.settled == (try Money("2", currency: .usd)))
    }

    @Test func settledRowCountsSettledAgainstEverythingOwed() throws {
        let events = [try expense("90")]
        let ledger = try book(events)
        let open = try #require(
            try NativeTripBalance.balances(try trip(events, payers: [2]), ledger: ledger, today: fixture.day).first)
        #expect(open.settled.amount == .zero)
        #expect(open.owed.amount == (try ExactDecimal("60")))
        let first = try #require(open.transfers.first)
        let partly = try trip(events, payers: [2], settlements: [.init(day: fixture.day, transfers: [first])])
        let after = try #require(try NativeTripBalance.balances(partly, ledger: ledger, today: fixture.day).first)
        #expect(after.settled.amount == (try ExactDecimal("30")))
        #expect(after.owed.amount == (try ExactDecimal("60")))
        #expect(after.settledShare == 0.5)
    }

    @Test func soloTripHasNoBalanceAndInvalidSharingIsRejected() throws {
        let events = [try expense("10")]
        let solo = try NativeOverviewTrip(
            definition: try trip(events, payers: [0]).definition, linkedEventIDs: [events[0].id.rawValue])
        #expect(try NativeTripBalance.balances(solo, ledger: book(events), today: fixture.day).isEmpty)
        #expect(throws: DomainValidationError.self) { try NativeTripSharing(members: ["You", "you"]) }
        #expect(throws: DomainValidationError.self) {
            try NativeTripSharing(members: ["You", "Ana"], payers: [UUID(): 2])
        }
    }

    @Test func removingAnUnusedPersonMovesLaterPayersAndSettlements() throws {
        let event = UUID()
        let paid = try NativeTripTransfer(from: 2, recipient: 0, amount: Money("20", currency: .eur))
        let settlement = NativeTripSettlement(day: fixture.day, transfers: [paid])
        let sharing = try NativeTripSharing(
            members: ["You", "Ann", "Bob", "Cat"], payers: [event: 3], settlements: [settlement])
        let next = try sharing.removingMembers(at: [1])
        #expect(next.members == ["You", "Bob", "Cat"])
        #expect(next.payers == [event: 2])
        #expect(next.settlements.first?.transfers.first?.from == 1)
        #expect(throws: DomainValidationError.self) { try sharing.removingMembers(at: [2]) }
        #expect(throws: DomainValidationError.self) { try sharing.removingMembers(at: [0]) }
        #expect(try NativeTripSharing(members: ["You", "Ann"]).removingMembers(at: [1]).members.isEmpty)
    }

    @Test func refundLargerThanExpenseSplitsExactly() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let refund = try EventComponent(metadata: metadata, purpose: .refund, amount: Money("10", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: refund.id)
        let move = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit, amount: Money("10", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [refund], movements: [move]))
        let eur = try #require(
            try NativeTripBalance.balances(trip([event], payers: [0]), ledger: book([event]), today: fixture.day).first)
        let shares = [try ExactDecimal("-3.34"), try ExactDecimal("-3.33"), try ExactDecimal("-3.33")]
        #expect(eur.share.map(\.amount) == shares)
        var total = ExactDecimal.zero
        for net in eur.net { total = try total.adding(net.amount) }
        #expect(total.isZero)
    }

    @Test func settledCurrencyStaysAfterItsRecordsAreUnlinked() throws {
        let events = [try expense("90")]
        let ledger = try book(events)
        let transfers = try #require(
            try NativeTripBalance.balances(trip(events, payers: [2]), ledger: ledger, today: fixture.day).first
        )
        .transfers
        let settled = try trip(events, payers: [2], settlements: [.init(day: fixture.day, transfers: transfers)])
        let unlinked = try settled.with(linkedEventIDs: [])
        let eur = try #require(try NativeTripBalance.balances(unlinked, ledger: ledger, today: fixture.day).first)
        #expect(eur.paid.allSatisfy { $0.isZero })
        #expect(!eur.isSettled)
    }

    @Test func unlinkingARecordDropsItsPayer() throws {
        let events = [try expense("10"), try expense("20")]
        let shared = try trip(events, payers: [1, 2])
        let changed = try shared.with(linkedEventIDs: [events[0].id.rawValue])
        #expect(changed.extras.sharing.payers == [events[0].id.rawValue: 1])
        #expect(changed.extras.sharing.members == ["You", "Ana", "Giorgi"])
    }
}
