import Foundation
import VeyrandiCore

/// Synthetic owed USD debt opened on 2026-01-01 with helpers for terms, payments and non-cash settlements.
struct DebtFixture {
    let metadata: RecordMetadata
    let debt: Debt
    let opened: FinancialDate

    init(
        principal: String = "1000", direction: DebtDirection = .owed, state: LifecycleState = .active,
        space: SpaceID = SpaceID()
    ) throws {
        // Records other than the debt stay active, so a trashed debt can own live settlements.
        metadata = try RecordMetadata(spaceID: space)
        debt = try Debt(
            metadata: RecordMetadata.fixture(spaceID: space, state: state),
            definition: DebtDefinition(name: "Loan", direction: direction, principal: Money(principal, currency: .usd)))
        opened = try CapitalCalculationFixture.date()
    }

    var reference: ScopedReference<Debt> { ScopedReference(spaceID: metadata.spaceID, id: debt.id) }

    func day(_ offset: Int) throws -> FinancialDate { try opened.adding(days: offset) }

    func context(cutoff: FinancialDate) throws -> FinancialCalculationContext {
        try CapitalCalculationFixture.context(metadata: metadata, cutoff: cutoff)
    }

    func terms(_ rate: String, from start: Int, to end: Int) throws -> DebtTerms {
        try DebtTerms(
            metadata: metadata, debt: reference,
            effective: FinancialDateRange(start: day(start), end: day(end)), annualRate: ExactDecimal(rate))
    }

    func input(
        terms: [DebtTerms] = [], settlements: [DatedDebtSettlement] = [], events: [LedgerEvent] = [],
        fees: [DatedDebtFee] = [], opened openedOffset: Int = 0, policy: DebtCalculationPolicy = .init()
    ) throws -> DebtCalculationInput {
        try DebtCalculationInput(
            debt: debt, opened: day(openedOffset),
            records: DebtCalculationRecords(terms: terms, settlements: settlements, events: events, fees: fees),
            policy: policy)
    }

    func fee(_ amount: String, on offset: Int) throws -> DatedDebtFee {
        try DatedDebtFee(date: day(offset), amount: Money(amount, currency: .usd))
    }

    func evaluate(_ input: DebtCalculationInput, cutoff: Int) throws -> FinancialCalculationResult<DebtPosition> {
        let context = try context(cutoff: day(cutoff))
        return try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
    }

    /// A USD cash payment whose event carries one component per positive portion.
    func payment(
        principal: String = "0", interest: String = "0", fees: String = "0", on offset: Int
    ) throws -> (settlement: DatedDebtSettlement, event: LedgerEvent) {
        let account = try Account(metadata: metadata, name: "Cash", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        let portions: [(ComponentPurpose, String)] = [
            (.debtPrincipal, principal), (.interest, interest), (.fee, fees),
        ]
        let components = try portions.compactMap { purpose, amount -> EventComponent? in
            let money = try Money(amount, currency: .usd)
            return money.isPositive ? try EventComponent(metadata: metadata, purpose: purpose, amount: money) : nil
        }
        let movements = try components.map {
            try AccountMovement(
                metadata: metadata, component: ScopedReference(spaceID: metadata.spaceID, id: $0.id), unit: unit,
                amount: $0.amount.negated())
        }
        let event = try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: day(offset)),
            content: LedgerEventContent(components: components, movements: movements))
        let total = try components.reduce(Money("0", currency: .usd)) { try $0.adding($1.amount) }
        let settlement = try DebtSettlement(
            metadata: metadata, debt: reference,
            kind: .payment(ScopedReference(spaceID: metadata.spaceID, id: components[0].id)),
            amounts: DebtSettlementAmounts(
                principal: Money(principal, currency: .usd), interest: Money(interest, currency: .usd),
                fees: Money(fees, currency: .usd), actualMoney: total))
        let parts = try components.map {
            try DebtActualPart(
                component: ScopedReference(spaceID: metadata.spaceID, id: $0.id), actualMoney: $0.amount)
        }
        return (DatedDebtSettlement(settlement, date: try day(offset), actualParts: parts), event)
    }

    /// A waiver or write-off.
    func noncash(
        _ kind: DebtSettlementKind = .waiver, principal: String = "0", interest: String = "0", fees: String = "0",
        on offset: Int, state: LifecycleState = .active
    ) throws -> DatedDebtSettlement {
        let record = try RecordMetadata.fixture(spaceID: metadata.spaceID, state: state)
        let settlement = try DebtSettlement(
            metadata: record, debt: reference, kind: kind,
            amounts: DebtSettlementAmounts(
                principal: Money(principal, currency: .usd), interest: Money(interest, currency: .usd),
                fees: Money(fees, currency: .usd)))
        return DatedDebtSettlement(settlement, date: try day(offset))
    }
}

func exact(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }

extension LifecycleState {
    static var trashedNow: LifecycleState { .trashed(removedAt: Date().addingTimeInterval(3600)) }
}
