import CostOfLifeCore
import Testing

struct FundingConsumptionTests {
    @Test func futureConsumptionCannotExceedItsAllocation() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, assigned: "300")
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("400", currency: .eur))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money("-400", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: executionDay(6)),
            content: .init(components: [component], movements: [movement]))
        records.events = [event]
        let use = try FundingUse(
            metadata: metadata, allocation: .init(spaceID: basis.spaceID, id: allocation.id),
            money: Money("400", currency: .eur), kind: .consumed(reference))
        records.uses = [use]
        #expect(throws: DomainValidationError.outOfRange("funding use")) {
            try fundingRun(basis: basis, records: records)
        }
    }

    @Test func transferPrincipalCannotConsumeReservedFunding() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        let first = try #require(records.units.first)
        let account = try Account(metadata: metadata, name: "Savings", type: .savings)
        let second = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .eur)
        records.accounts.append(account)
        records.units.append(second)
        records.balances[ScopedReference(spaceID: basis.spaceID, id: second.id)] = .anchored(
            Money(.zero, currency: .eur))
        let component = try EventComponent(
            metadata: metadata, purpose: .transferPrincipal, amount: Money("100", currency: .eur))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let outgoing = try AccountMovement(
            metadata: metadata, component: reference, unit: first, amount: Money("-100", currency: .eur))
        let incoming = try AccountMovement(
            metadata: metadata, component: reference, unit: second, amount: Money("100", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: executionDay(3)),
            content: LedgerEventContent(components: [component], movements: [outgoing, incoming]))
        records.events = [event]
        let allocation = try #require(records.allocations.first)
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("100", currency: .eur), kind: .consumed(reference))
        records.uses = [use]
        #expect(throws: DomainValidationError.self) { try fundingRun(basis: basis, records: records) }
    }
}
