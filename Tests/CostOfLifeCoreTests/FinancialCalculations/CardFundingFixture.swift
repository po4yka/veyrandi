import CostOfLifeCore

struct CardFundingFixture {
    let base: FinancialEngineFixture
    let read: CardFundingRead
    let request: CardFundingRequest
    let reserve: FundingTarget
    let cardUnit: AccountUnit
    init() throws {
        base = try FinancialEngineFixture()
        let card = try Account(metadata: base.metadata, name: "Synthetic credit card", type: .credit)
        cardUnit = try AccountUnit(
            metadata: base.metadata,
            account: .init(spaceID: base.metadata.spaceID, id: card.id), currency: .usd)
        let envelope = try FundingTarget(
            metadata: base.metadata, name: "Envelope", definition: .init(purpose: .envelope))
        reserve = try FundingTarget(
            metadata: base.metadata, name: "Card reserve", definition: .init(purpose: .debtRepayment))
        let allocation = try FundingAllocation(
            metadata: base.metadata,
            target: .init(spaceID: base.metadata.spaceID, id: envelope.id),
            assignment: .init(money: Money("100", currency: .usd), source: .accountUnit(base.reference)))
        let component = try EventComponent(
            metadata: base.metadata, purpose: .expense, amount: Money("40", currency: .usd))
        let movement = try AccountMovement(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: component.id), unit: cardUnit,
            amount: Money("-40", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: base.metadata.createdAt),
            content: .init(components: [component], movements: [movement]))
        var records = FundingRecords()
        records.accounts = [base.account, card]; records.units = [base.unit, cardUnit]
        records.balances = [
            base.reference: .anchored(try Money("1000", currency: .usd)),
            .init(spaceID: base.metadata.spaceID, id: cardUnit.id): .anchored(try Money("-40", currency: .usd)),
        ]
        records.targets = [envelope, reserve]; records.allocations = [allocation]; records.events = [event]
        let binding = try CardReserveBinding(
            metadata: base.metadata,
            card: .init(spaceID: base.metadata.spaceID, id: cardUnit.id),
            target: .init(spaceID: base.metadata.spaceID, id: reserve.id))
        read = CardFundingRead(
            funding: try .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records),
            bindings: [binding])
        request = CardFundingRequest(
            binding: .init(spaceID: base.metadata.spaceID, id: binding.id),
            allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id),
            actual: .init(spaceID: base.metadata.spaceID, id: component.id),
            adjustment: try .init(amount: Money("40", currency: .usd), action: .purchase))
    }
}
