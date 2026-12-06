import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewContentTests {
    @Test func defaultLayoutAndWorkEquivalentUseExactInputs() throws {
        let fixture = try NativeEntryFixture()
        let scope = NativeOverviewScope(ownerID: fixture.principal, spaceID: fixture.space)
        let state = try NativeOverviewState(scope: scope)
        #expect(
            state.blocks.map { String(describing: $0.kind) } == [
                "cashFlow", "week", "topSpending", "netWorth", "liabilities", "assets", "goals", "accounts",
                "upcomingPayments", "categories", "context", "insights",
            ])
        #expect(state.cashFlowMode == .overTime)
        let work = try NativeOverviewWorkInsight(
            cost: .price(name: "Synthetic laptop", amount: Money("100", currency: .eur)),
            earnings: .entered(netPay: Money("1000", currency: .eur), paidHours: ExactDecimal("160")),
            period: FinancialDateRange(start: fixture.day, end: fixture.day))
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let result = try NativeWorkComparison.resolve(work, jobs: [], plans: [], book: book, read: read).get()
            .calculate(read: read, cutoff: fixture.day)
        #expect(result?.workHours == ExactRational(ExactDecimal(integer: 16)))
        #expect(result?.incomePeriods == ExactRational(try ExactDecimal("0.1")))
    }

    @Test func tripLinksRejectWrongScopeAndDoNotChangeAcceptedBalances() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let event = try fixture.transfer()
        book = try book.applying(fixture.command("linked-transfer", [.event(event)]), at: fixture.instant).book
        let read = try fixture.read(book)
        let scope = NativeOverviewScope(ownerID: fixture.principal, spaceID: fixture.space)
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic trip", kind: .trip,
                dates: .init(start: fixture.day.adding(days: 3), end: fixture.day.adding(days: 7)),
                budget: Money("500", currency: .eur)), linkedEventIDs: [event.id.rawValue])
        try trip.requireValidLinks(in: read, scope: scope)
        let projection = try NativeOverviewTripProjection.calculate(trip: trip, read: read, today: fixture.day)
        #expect(projection.spent?.money == Money(ExactDecimal(integer: 2), currency: .eur))
        #expect(projection.sourceEventIDs == [event.id.rawValue])
        #expect(read.ledger == book)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try trip.requireValidLinks(in: read, scope: .init(ownerID: fixture.principal, spaceID: SpaceID()))
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try trip.requireValidLinks(in: read, scope: .init(ownerID: EntityID(), spaceID: fixture.space))
        }
        let invalid = try NativeOverviewTrip(definition: trip.definition, linkedEventIDs: [UUID()])
        #expect(throws: DomainValidationError.self) { try invalid.requireValidLinks(in: read, scope: scope) }
    }

    @Test func archivedAcceptedLinksRemainValidButTrashedLinksRemainUnavailable() throws {
        let fixture = try NativeEntryFixture()
        let original = try fixture.transfer()
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic historical trip", kind: .trip,
                dates: .init(start: fixture.day, end: fixture.day), budget: Money("500", currency: .eur)),
            linkedEventIDs: [original.id.rawValue])
        let scope = NativeOverviewScope(ownerID: fixture.principal, spaceID: fixture.space)
        let expectedCost = try Money("2", currency: .eur)
        for state in [LifecycleState.archived, .trashed(removedAt: fixture.instant)] {
            let event = try LedgerEvent(
                id: original.id, metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
                dates: original.dates, content: original.content)
            var book = try LedgerBook(
                spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
                units: [fixture.sourceUnit, fixture.destinationUnit],
                openings: [fixture.sourceOpening, fixture.destinationOpening], events: [event])
            if state != .archived {
                let removedAt = fixture.instant.addingTimeInterval(1)
                let removal = try NativeRecordActions.trash(
                    [.init(spaceID: fixture.space, id: event.id)], book: book,
                    deviceID: fixture.device, operationID: UUID(), at: removedAt)
                book = try book.applying(removal, at: removedAt).book
            }
            let read = try fixture.read(book)
            let result = try NativeOverviewTripProjection.calculate(trip: trip, read: read, today: fixture.day)
            if state == .archived {
                try trip.requireValidLinks(in: read, scope: scope)
                #expect(result.spent?.money == expectedCost)
                #expect(result.unavailableEventIDs.isEmpty)
            } else {
                #expect(throws: DomainValidationError.self) { try trip.requireValidLinks(in: read, scope: scope) }
                #expect(result.spent == nil)
                #expect(result.unavailableEventIDs == trip.linkedEventIDs)
            }
        }
    }

    @Test func restoredInputsRebindKnownLinksAndKeepExpiredLinksExplicitlyUnavailable() throws {
        let fixture = try NativeEntryFixture()
        let event = try fixture.transfer(), missing = UUID()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(fixture.command("linked-restored-transfer", [.event(event)]), at: fixture.instant).book
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic restored trip", kind: .trip,
                dates: .init(start: fixture.day, end: fixture.day), budget: Money("100", currency: .eur)),
            linkedEventIDs: [event.id.rawValue, missing], isClosed: true)
        let original = try NativeOverviewState(
            scope: .init(ownerID: fixture.principal, spaceID: fixture.space),
            blocks: [.init(kind: .week, hidden: true)], cashFlowMode: .flow, trips: [trip])
        let rebuilt = try LedgerRestore.rebuild(book, destination: SpaceID())
        let owner = EntityID<LocalIdentity>()
        let restored = try original.restoring(using: rebuilt, ownerID: owner)
        let read = try FinancialEngineRead(
            ledger: rebuilt.book,
            basis: .init(
                spaceID: rebuilt.book.spaceID, principal: owner, storeID: UUID(),
                storeGeneration: rebuilt.book.generation,
                accessRevision: .init(spaceID: rebuilt.book.spaceID, generation: .initial)))
        let context = try #require(restored.trips.first)
        let projection = try NativeOverviewTripProjection.calculate(trip: context, read: read, today: fixture.day)
        try restored.scope.require(read)
        #expect(restored.blocks == original.blocks)
        #expect(restored.cashFlowMode == .flow)
        #expect(context.isClosed)
        #expect(context.linkedEventIDs == Set(rebuilt.book.events.map { $0.id.rawValue }).union([missing]))
        #expect(projection.unavailableEventIDs == [missing])
        #expect(projection.spent == nil)
        #expect(original.trips.first?.linkedEventIDs == [event.id.rawValue, missing])
    }

    @Test func invalidInputsAndDuplicateContentAreRejected() throws {
        let fixture = try NativeEntryFixture()
        let period = try FinancialDateRange(start: fixture.day, end: fixture.day)
        for (price, pay, hours) in [("-1", "100", "10"), ("1", "0", "10"), ("1", "100", "0")] {
            #expect(throws: DomainValidationError.self) {
                try NativeOverviewWorkInsight(
                    cost: .price(name: "Synthetic work", amount: Money(price, currency: .eur)),
                    earnings: .entered(netPay: Money(pay, currency: .eur), paidHours: ExactDecimal(hours)),
                    period: period)
            }
        }
        let scope = NativeOverviewScope(ownerID: fixture.principal, spaceID: fixture.space)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try NativeOverviewState(scope: scope, blocks: [.init(kind: .accounts), .init(kind: .accounts)])
        }
        #expect(try NativeOverviewState(scope: scope, blocks: []).blocks.isEmpty)
        #expect(try NativeOverviewState(scope: scope, blocks: [.init(kind: .cashFlow, hidden: true)]).blocks[0].hidden)
    }
}
