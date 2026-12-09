import Foundation
import Testing
import VeyrandiCore

struct FundingConsumptionTests {
    @Test func futureConsumptionCannotExceedItsAllocation() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, assigned: "300")
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("400", currency: .eur))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money("-400", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: executionDay(6), recordedAt: Date(timeIntervalSince1970: 0)),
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

    @Test func consumptionOfATrashedActualReturnsToTheAllocation() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, assigned: "300")
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let componentID = EntityID<EventComponent>()
        let reference = ScopedReference(spaceID: basis.spaceID, id: componentID)
        records.uses = [
            try FundingUse(
                metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                allocation: .init(spaceID: basis.spaceID, id: allocation.id),
                money: Money("200", currency: .eur), kind: .consumed(reference))
        ]
        func run(_ state: LifecycleState) throws -> FundingRun {
            let metadata = try RecordMetadata.fixture(
                spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state)
            let component = try EventComponent(
                id: componentID, metadata: metadata, purpose: .expense, amount: Money("200", currency: .eur))
            let movement = try AccountMovement(
                metadata: metadata, component: reference, unit: unit, amount: Money("-200", currency: .eur))
            records.events = [
                try LedgerEvent(
                    metadata: metadata,
                    dates: .init(financialDate: executionDay(3), recordedAt: Date(timeIntervalSince1970: 0)),
                    content: .init(components: [component], movements: [movement]))
            ]
            return try fundingRun(basis: basis, records: records)
        }
        #expect(try run(.active).outstanding[allocation.id] == (try Money("100", currency: .eur)))
        let trashed = try run(.trashed(removedAt: Date(timeIntervalSince1970: 100)))
        #expect(trashed.outstanding[allocation.id] == (try Money("300", currency: .eur)))
        #expect(trashed.actualCoverage.isEmpty)
        #expect(trashed.inactiveConsumption == [reference])

        var mutation = FundingMutation()
        mutation.uses = [
            try FundingUse(
                metadata: RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                allocation: .init(spaceID: basis.spaceID, id: allocation.id),
                money: Money("50", currency: .eur), kind: .consumed(reference))
        ]
        #expect(throws: DomainValidationError.missingReference("funding consumption actual")) {
            try FundingEngine.accept(run: trashed, mutation: mutation, currentReadBasis: basis)
        }

        records.events = []
        #expect(throws: DomainValidationError.missingReference("funding consumption actual")) {
            try fundingRun(basis: basis, records: records)
        }
    }

    @Test func consumptionAboveACorrectedRecordIsInactiveAndReported() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, assigned: "300")
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let componentID = EntityID<EventComponent>()
        let reference = ScopedReference(spaceID: basis.spaceID, id: componentID)
        func use(_ amount: String) throws -> FundingUse {
            try FundingUse(
                metadata: metadata, allocation: .init(spaceID: basis.spaceID, id: allocation.id),
                money: Money(amount, currency: .eur), kind: .consumed(reference))
        }
        records.uses = [try use("120"), try use("80")]
        func run(recordAmount: String) throws -> FundingRun {
            let component = try EventComponent(
                id: componentID, metadata: metadata, purpose: .expense, amount: Money(recordAmount, currency: .eur))
            let movement = try AccountMovement(
                metadata: metadata, component: reference, unit: unit,
                amount: Money(recordAmount, currency: .eur).negated())
            records.events = [
                try LedgerEvent(
                    metadata: metadata,
                    dates: .init(financialDate: executionDay(3), recordedAt: Date(timeIntervalSince1970: 0)),
                    content: .init(components: [component], movements: [movement]))
            ]
            return try fundingRun(basis: basis, records: records)
        }
        let before = try run(recordAmount: "200")
        #expect(before.outstanding[allocation.id] == (try Money("100", currency: .eur)))
        #expect(before.inactiveConsumption.isEmpty)

        let corrected = try run(recordAmount: "150")
        #expect(corrected.outstanding[allocation.id] == (try Money("300", currency: .eur)))
        #expect(corrected.actualCoverage.isEmpty)
        #expect(corrected.inactiveConsumption == [reference])
        #expect(corrected.isComplete == before.isComplete)

        var mutation = FundingMutation()
        mutation.uses = [try use("10")]
        #expect(throws: DomainValidationError.outOfRange("funding actual consumption")) {
            try FundingEngine.accept(run: corrected, mutation: mutation, currentReadBasis: basis)
        }
    }

    @Test func transferPrincipalCannotConsumeReservedFunding() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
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
            metadata: metadata,
            dates: DateRoles(financialDate: executionDay(3), recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: [component], movements: [outgoing, incoming]))
        records.events = [event]
        let allocation = try #require(records.allocations.first)
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("100", currency: .eur), kind: .consumed(reference))
        records.uses = [use]
        #expect(throws: DomainValidationError.self) { try fundingRun(basis: basis, records: records) }
    }

    @Test func consumptionRateIsSelectedAsOfTheActualDateNotTheCutoff() throws {
        let future = try consumptionRun(actualDay: 6, rateDay: 6)
        #expect(future.outstanding.values.first == (try Money("100", currency: .eur)))

        #expect(throws: DomainValidationError.currencyMismatch) {
            try consumptionRun(actualDay: 3, rateDay: 4)
        }
        let past = try consumptionRun(actualDay: 3, rateDay: 3)
        #expect(past.outstanding.values.first == (try Money("0", currency: .eur)))
        let coverage = try #require(past.actualCoverage.first)
        #expect(coverage.exactNative.value == (try ExactRational(ExactDecimal("120"))))
    }

    private func consumptionRun(actualDay: Int, rateDay: Int) throws -> FundingRun {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let account = try Account(metadata: metadata, name: "Bank", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id), currency: .usd)
        let target = try FundingTarget(metadata: metadata, name: "Trip", definition: FundingDefinition(purpose: .plan))
        let allocation = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: basis.spaceID, id: target.id),
            assignment: FundingAssignment(money: Money("100", currency: .eur)))
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("120", currency: .usd))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money("-120", currency: .usd))
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: executionDay(actualDay), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement]))
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
            money: Money("100", currency: .eur), kind: .consumed(reference))
        var records = FundingRecords()
        records.accounts = [account]
        records.units = [unit]
        records.balances = [
            ScopedReference(spaceID: basis.spaceID, id: unit.id): .anchored(try Money("1000", currency: .usd))
        ]
        records.targets = [target]
        records.allocations = [allocation]
        records.events = [event]
        records.uses = [use]
        let reporting = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.1"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay(1)))
        records.rates = [reporting]
        records.consumptionRates[use.id] = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay(rateDay)))
        records.consumptionQuantization[use.id] = try DecimalQuantization(scale: 2)
        let read = try FundingRead(basis: basis, cutoff: executionDay(), reportingCurrency: .usd, records: records)
        return try FundingEngine.evaluate(read: read, currentReadBasis: basis)
    }
}

struct FundingDepositRetentionTests {
    private func run(consuming purpose: ComponentPurpose, movement: String) throws -> FundingRun {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis, assigned: "300")
        let unit = try #require(records.units.first)
        let allocation = try #require(records.allocations.first)
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: Money("200", currency: .eur))
        let reference = ScopedReference(spaceID: basis.spaceID, id: component.id)
        let moved = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money(movement, currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: executionDay(3), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [moved]))
        let use = try FundingUse(
            metadata: metadata, allocation: .init(spaceID: basis.spaceID, id: allocation.id),
            money: Money("200", currency: .eur), kind: .consumed(reference))
        records.events = [event]
        records.uses = [use]
        return try fundingRun(basis: basis, records: records)
    }

    @Test func aDepositExposureConsumesTheFundingThatPaidIt() throws {
        let funding = try run(consuming: .depositExposure, movement: "-200")
        #expect(funding.outstanding.values.first == (try Money("100", currency: .eur)))
    }

    @Test func aRetainedDepositCannotConsumeFundingAgain() throws {
        #expect(throws: DomainValidationError.missingReference("funding consumption actual")) {
            try run(consuming: .retainedDeposit, movement: "0")
        }
    }
}
