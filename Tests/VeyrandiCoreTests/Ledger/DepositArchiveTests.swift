import Foundation
import Testing
import VeyrandiCore

struct DepositArchiveTests {
    private let fixture: LedgerFixture
    private let day: FinancialDate
    private let rate: ExchangeRateBasis

    init() throws {
        fixture = try LedgerFixture()
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.915"),
            provenance: .init(source: "Accepted", date: day))
    }

    private func event(
        _ purpose: ComponentPurpose, usd: String, eur: String, settles: LedgerEvent?, state: LifecycleState = .active
    ) throws -> LedgerEvent {
        let space = fixture.metadata.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0), state: state)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: Money(usd, currency: .usd))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id), unit: fixture.unit,
            amount: Money(eur, currency: .eur))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(
                    conversionRates: [rate], settles: settles.map { .init(spaceID: space, id: $0.id) })))
    }

    private func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("500", currency: .eur), date: day)
        return try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening], events: events)
    }

    @Test func anArchivedReturnStillCountsAgainstItsDeposit() throws {
        let deposit = try event(.depositExposure, usd: "100", eur: "-91.50", settles: nil)
        let archived = try event(.depositReturn, usd: "100", eur: "91.50", settles: deposit, state: .archived)
        let second = try event(.depositReturn, usd: "100", eur: "91.50", settles: deposit)
        let one = try book([deposit, archived])
        #expect(
            try one.balance(for: .init(spaceID: fixture.metadata.spaceID, id: fixture.unit.id), asOf: day).basis
                == .anchored(Money("500", currency: .eur)))
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try book([deposit, archived, second])
        }
    }
}

extension DepositArchiveTests {
    @Test func restoringTwiceKeepsTheCashReturnAndItsPurgedSource() throws {
        let deposit = try event(.depositExposure, usd: "100", eur: "-91.50", settles: nil)
        let returned = try event(.depositReturn, usd: "100", eur: "91.50", settles: deposit)
        let active = try book([deposit, returned])
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "remove deposit",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: active.spaceID, id: deposit.id)), revision: .initial)
                ]), operations: [.trashEvents([deposit.id])], authorDeviceID: UUID())
        let trashed = try active.applying(command, at: fixture.metadata.createdAt).book
        let cutoff = try #require(trashed.trash.first).group.purgeAfter
        var copy = try trashed.purgingExpiredTrash(at: cutoff)
        for _ in 0..<2 {
            copy = try LedgerRestore.rebuild(copy, destination: SpaceID()).book
            let survivor = try #require(copy.events.first)
            let original = try #require(survivor.content.annotations.settles)
            #expect(copy.events.count == 1)
            #expect(copy.execution.purgedEventIDs == [original.id])
            #expect(original.spaceID == copy.spaceID)
            #expect(survivor.movements.first?.amount == (try Money("91.50", currency: .eur)))
        }
    }
}
