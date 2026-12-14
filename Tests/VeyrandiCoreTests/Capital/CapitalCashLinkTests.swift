import Foundation
import Testing
import VeyrandiCore

struct HoldingCashLinkTests {
    private func input(
        _ scenario: HoldingScenario, kind: AssetMovementKind, event: LedgerEvent?, eventDate: Int = 2,
        listed: Bool = true, position: AssetPosition? = nil, units: [AccountUnit] = []
    ) throws -> AssetPositionInput {
        let reference = event.map { ScopedReference<LedgerEvent>(spaceID: scenario.metadata.spaceID, id: $0.id) }
        let movement = try AssetMovement(
            metadata: scenario.metadata, position: scenario.positionReference,
            definition: AssetMovementDefinition(
                kind: kind, quantity: ExactDecimal("1"), date: CapitalCalculationFixture.date(eventDate),
                cashEvent: reference))
        return AssetPositionInput(
            position: position ?? scenario.position, asset: scenario.assetRecord, movements: [movement],
            events: listed ? event.map { [$0] } ?? [] : [], accountUnits: units)
    }

    private func event(
        _ scenario: HoldingScenario, day: Int = 2, outgoing: Bool, unit: AccountUnit? = nil
    ) throws -> LedgerEvent {
        try CapitalCalculationFixture.assetEvent(
            scenario.metadata, gross: "10", on: CapitalCalculationFixture.date(day), outgoing: outgoing, unit: unit)
    }

    @Test func missingCashEventIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try event(scenario, outgoing: true)
        let missing = try input(scenario, kind: .acquisition, event: cash, listed: false)
        #expect(throws: DomainValidationError.missingReference("movement cash event")) {
            try scenario.evaluate(missing)
        }
    }

    @Test func cashEventOnAnotherDateIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try event(scenario, day: 3, outgoing: true)
        #expect(throws: DomainValidationError.missingReference("movement cash event")) {
            try scenario.evaluate(input(scenario, kind: .acquisition, event: cash))
        }
    }

    @Test(arguments: [(AssetMovementKind.acquisition, false), (.disposal, true)])
    func cashInTheWrongDirectionIsRejected(kind: AssetMovementKind, outgoing: Bool) throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try event(scenario, outgoing: outgoing)
        #expect(throws: DomainValidationError.invalidValue("movement cash direction")) {
            try scenario.evaluate(input(scenario, kind: kind, event: cash))
        }
    }

    @Test(arguments: [AssetMovementKind.transferIn, .transferOut])
    func transferWithACashEventIsRejected(kind: AssetMovementKind) throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try event(scenario, outgoing: true)
        #expect(throws: DomainValidationError.invalidValue("transfer cash event")) {
            try scenario.evaluate(input(scenario, kind: kind, event: cash))
        }
    }

    @Test(arguments: [(AssetMovementKind.acquisition, true, "6"), (.disposal, false, "4")])
    func validCashEventIsAccepted(kind: AssetMovementKind, outgoing: Bool, quantity: String) throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try event(scenario, outgoing: outgoing)
        let result = try scenario.evaluate(input(scenario, kind: kind, event: cash))
        #expect(result.value?.quantity == (try HoldingExpect.decimal(quantity)))
    }

    @Test func cashOnAnotherAccountIsRejectedAndOnTheSameAccountAccepted() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let broker = try CapitalCalculationFixture.brokerUnit(scenario.metadata)
        let other = try CapitalCalculationFixture.brokerUnit(scenario.metadata)
        let stated = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata, asset: scenario.asset,
            account: ScopedReference(spaceID: scenario.metadata.spaceID, id: broker.account.id),
            basis: scenario.position.basis)
        let onBroker = try event(scenario, outgoing: true, unit: broker.unit)
        let onOther = try event(scenario, outgoing: true, unit: other.unit)
        let units = [broker.unit, other.unit]
        #expect(throws: DomainValidationError.invalidValue("cash account")) {
            try scenario.evaluate(input(scenario, kind: .acquisition, event: onOther, position: stated, units: units))
        }
        #expect(throws: DomainValidationError.missingReference("cash account unit")) {
            try scenario.evaluate(input(scenario, kind: .acquisition, event: onBroker, position: stated))
        }
        let accepted = try scenario.evaluate(
            input(scenario, kind: .acquisition, event: onBroker, position: stated, units: units))
        #expect(accepted.value?.quantity == (try HoldingExpect.decimal("6")))
    }
}

struct HistoryCashLinkTests {
    private func records(
        _ metadata: RecordMetadata, accountUnit: AccountUnit, statedAccount: Account?, suppliedUnits: Bool = true
    ) throws -> CostBasisRecords {
        let base = try CapitalCalculationFixture.position(metadata)
        let position = try AssetPosition(
            id: base.id, metadata: metadata, asset: base.asset,
            account: statedAccount.map { ScopedReference(spaceID: metadata.spaceID, id: $0.id) }, basis: base.basis)
        let reference = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: reference,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let event = try CapitalCalculationFixture.assetEvent(
            metadata, gross: "50", on: CapitalCalculationFixture.date(2), unit: accountUnit)
        let sale = try Trade(
            metadata: metadata, position: reference,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: event.id),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal("1"), gross: Money("50", currency: .usd),
                fees: Money("0", currency: .usd), date: CapitalCalculationFixture.date(2)))
        let disposal = try LotDisposal(
            metadata: metadata, lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: sale.id), quantity: ExactDecimal("1"))
        return CostBasisRecords(
            position: position, lots: [lot], trades: [sale], disposals: [disposal], events: [event],
            accountUnits: suppliedUnits ? [accountUnit] : [])
    }

    private func evaluate(_ records: CostBasisRecords, _ metadata: RecordMetadata) throws -> CostBasisHistory? {
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(5))
        return try CostBasisEngine.evaluate(records, context: context, currentBasis: context.basis).value
    }

    @Test func tradeCashOnAnotherAccountIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let stated = try CapitalCalculationFixture.brokerUnit(metadata).account
        let otherUnit = try CapitalCalculationFixture.brokerUnit(metadata).unit
        let records = try records(metadata, accountUnit: otherUnit, statedAccount: stated)
        #expect(throws: DomainValidationError.invalidValue("cash account")) {
            try evaluate(records, metadata)
        }
    }

    @Test func aPositionWithoutAnAccountSkipsTheCheck() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let unit = try CapitalCalculationFixture.brokerUnit(metadata).unit
        let records = try records(metadata, accountUnit: unit, statedAccount: nil, suppliedUnits: false)
        #expect(try evaluate(records, metadata)?.inventory.lots.first?.quantity == (try ExactDecimal("2")))
    }

    @Test func aMissingAccountUnitIsAMissingReference() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let broker = try CapitalCalculationFixture.brokerUnit(metadata)
        let records = try records(
            metadata, accountUnit: broker.unit, statedAccount: broker.account, suppliedUnits: false)
        #expect(throws: DomainValidationError.missingReference("cash account unit")) {
            try evaluate(records, metadata)
        }
    }

    @Test func tradeCashOnTheStatedAccountIsAccepted() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let broker = try CapitalCalculationFixture.brokerUnit(metadata)
        let records = try records(metadata, accountUnit: broker.unit, statedAccount: broker.account)
        #expect(try evaluate(records, metadata)?.inventory.lots.first?.quantity == (try ExactDecimal("2")))
    }
}

struct CapitalReconciliationTests {
    private func reconcile(holdingQuantity: String, historyQuantity: String) throws {
        let scenario = try HoldingScenario(quantity: holdingQuantity, cost: "30")
        let holding = try #require(
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord), cutoffDay: 5
            ).value)
        let position = try AssetPosition(
            id: scenario.position.id, metadata: scenario.metadata, asset: scenario.asset,
            basis: PositionBasis(
                quantity: ExactDecimal(historyQuantity), cost: Money("20", currency: .usd),
                asOf: CapitalCalculationFixture.date()))
        let lot = try CostLot(
            metadata: scenario.metadata, position: scenario.positionReference,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal(historyQuantity),
                cost: Money("20", currency: .usd)))
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(5))
        let history = try #require(
            try CostBasisEngine.evaluate(
                CostBasisRecords(position: position, lots: [lot]), context: context, currentBasis: context.basis
            ).value)
        try CapitalReconciliation.requireMatching(holding: holding, history: history)
    }

    @Test func differingQuantitiesConflict() throws {
        #expect(throws: DomainValidationError.conflict) { try reconcile(holdingQuantity: "3", historyQuantity: "2") }
    }

    @Test func equalQuantitiesReconcile() throws {
        try reconcile(holdingQuantity: "3", historyQuantity: "3")
    }

    @Test func differentDatesConflict() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let holding = try #require(
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord), cutoffDay: 4
            ).value)
        let lot = try CostLot(
            metadata: scenario.metadata, position: scenario.positionReference,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("30", currency: .usd)))
        let context = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(5))
        let history = try #require(
            try CostBasisEngine.evaluate(
                CostBasisRecords(position: scenario.position, lots: [lot]), context: context,
                currentBasis: context.basis
            ).value)
        #expect(throws: DomainValidationError.conflict) {
            try CapitalReconciliation.requireMatching(holding: holding, history: history)
        }
    }
}
