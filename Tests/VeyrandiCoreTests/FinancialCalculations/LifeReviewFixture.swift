import Testing
import VeyrandiCore

/// One synthetic bill with a personal share and one shared share, built on the shared engine fixture.
struct BillReviewParts {
    let event: LedgerEvent
    let bill: SplitBill
    let owner: BillParticipant
    let guest: BillParticipant
    let personal: BillShare
    let shared: BillShare
}

struct LifeReviewFixture {
    let base: FinancialEngineFixture
    var space: SpaceID { base.metadata.spaceID }

    init() throws { base = try FinancialEngineFixture() }

    func parts(
        total: String = "100", personal: String = "60", shared: String = "40",
        debt: Debt? = nil, actualDate: FinancialDate? = nil
    ) throws -> BillReviewParts {
        let event = try base.expense(total, on: actualDate)
        let component = try #require(event.components.first)
        let bill = try SplitBill(
            metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: space, id: component.id), total: Money(total, currency: .usd))
        let ref = ScopedReference(spaceID: space, id: bill.id)
        let owner = try BillParticipant(metadata: base.metadata, bill: ref, name: "Owner")
        let guest = try BillParticipant(metadata: base.metadata, bill: ref, name: "Guest")
        let personalShare = try BillShare(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: space, id: owner.id), amount: Money(personal, currency: .usd),
                personal: true))
        let sharedShare = try BillShare(
            metadata: base.metadata, bill: ref,
            definition: .init(
                participant: .init(spaceID: space, id: guest.id), amount: Money(shared, currency: .usd),
                personal: false, receivable: debt.map { .init(spaceID: space, id: $0.id) }))
        return .init(
            event: event, bill: bill, owner: owner, guest: guest, personal: personalShare, shared: sharedShare)
    }

    var removedMetadata: RecordMetadata {
        get throws {
            try RecordMetadata.fixture(
                spaceID: space, createdAt: base.metadata.createdAt, state: .trashed(removedAt: base.metadata.createdAt))
        }
    }

    func removedShare(of bill: ScopedReference<SplitBill>) throws -> BillShare {
        try BillShare(
            metadata: removedMetadata, bill: bill,
            definition: .init(
                participant: .init(spaceID: space, id: EntityID<BillParticipant>()),
                amount: Money("7", currency: .usd), personal: false))
    }

    func debt(
        principal: String, liabilityAccount: AccountUnit? = nil, direction: DebtDirection = .receivable
    ) throws -> Debt {
        try Debt(
            metadata: base.metadata,
            definition: .init(
                name: "Synthetic receivable", direction: direction, principal: Money(principal, currency: .usd),
                liabilityAccount: liabilityAccount.map { .init(spaceID: space, id: $0.id) }))
    }

    func positionUnit() throws -> (Account, AccountUnit) {
        let account = try Account(metadata: base.metadata, name: "Loan position", type: .credit)
        let unit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        return (account, unit)
    }

    /// A repayment actual that only adds cash.
    func receipt(_ amount: String, on date: FinancialDate? = nil) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: .debtPrincipal, amount: money)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: space, id: component.id), unit: base.unit,
            amount: money)
        return try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: date ?? base.day),
            content: .init(components: [component], movements: [movement]))
    }

    /// A repayment actual: the position unit decreases by `position` while cash increases by `cash`.
    func balancedReceipt(
        position: String, cash: String, component amount: String? = nil, positionUnit: AccountUnit,
        on date: FinancialDate? = nil
    ) throws -> LedgerEvent {
        let cashMoney = try Money(cash, currency: .usd)
        let positionMoney = try Money(position, currency: .usd)
        let component = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal,
            amount: amount.map { try Money($0, currency: .usd) } ?? cashMoney)
        let ref = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movements = try [
            AccountMovement(metadata: base.metadata, component: ref, unit: base.unit, amount: cashMoney),
            AccountMovement(
                metadata: base.metadata, component: ref, unit: positionUnit, amount: positionMoney.negated()),
        ]
        return try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: date ?? base.day),
            content: .init(components: [component], movements: movements))
    }

    func eurUnit() throws -> (Account, AccountUnit) {
        let account = try Account(metadata: base.metadata, name: "Euro account", type: .bank)
        let unit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        return (account, unit)
    }

    /// An accepted EUR to USD rate dated `date`.
    func eurRate(_ value: String, on date: FinancialDate) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "Synthetic", date: date))
    }

    /// A EUR component that adds `amount` to the EUR unit, with the accepted rates of the event.
    func eurEvent(
        _ purpose: ComponentPurpose, _ amount: String, unit: AccountUnit, rates: [ExchangeRateBasis] = [],
        on date: FinancialDate? = nil
    ) throws -> LedgerEvent {
        let money = try Money(amount, currency: .eur)
        let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: space, id: component.id), unit: unit, amount: money)
        return try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: date ?? base.day),
            content: .init(components: [component], movements: [movement], annotations: .init(conversionRates: rates)))
    }

    func source(
        _ events: [LedgerEvent], extra: [(Account, AccountUnit)] = [], cutoff: FinancialDate? = nil
    ) throws -> FinancialLedgerRead {
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: cutoff ?? base.day, reportingCurrency: .usd)
        let ledger = try LedgerBook(
            spaceID: space, accounts: [base.account] + extra.map(\.0), units: [base.unit] + extra.map(\.1),
            openings: [base.opening], events: events)
        return try FinancialLedgerRead(context: context, ledger: ledger)
    }

    func read(
        _ parts: BillReviewParts, source: FinancialLedgerRead, debts: [Debt] = [],
        shares: [BillShare]? = nil, settlements: [BillSettlement] = []
    ) -> BillCalculationRead {
        .init(
            source: source, bill: parts.bill, parties: .init(participants: [parts.owner, parts.guest], debts: debts),
            shares: shares ?? [parts.personal, parts.shared], settlements: settlements)
    }

    func received(
        _ share: BillShare, _ amount: String, actual event: LedgerEvent, on date: FinancialDate? = nil
    ) throws -> BillSettlement {
        let component = try #require(event.components.first)
        return try BillSettlement(
            metadata: base.metadata, share: .init(spaceID: space, id: share.id), date: date ?? base.day,
            amount: Money(amount, currency: .usd), kind: .received(.init(spaceID: space, id: component.id)))
    }
}
