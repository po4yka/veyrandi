import Foundation
import VeyrandiCore

enum CapitalCalculationFixture {
    static func date(_ day: Int = 1, month: Int = 1, year: Int = 2026) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }
    static func context(metadata: RecordMetadata, cutoff: FinancialDate) throws -> FinancialCalculationContext {
        let basis = try CalculationReadBasis(
            spaceID: metadata.spaceID, principal: EntityID(), storeID: UUID(),
            storeGeneration: .initial, accessRevision: AccessRevision(spaceID: metadata.spaceID, generation: .initial))
        return try FinancialCalculationContext(basis: basis, cutoff: cutoff, reportingCurrency: .usd)
    }
    static func position(
        _ metadata: RecordMetadata, quantity: String = "3", cost: String? = "100"
    ) throws -> AssetPosition {
        try AssetPosition(
            metadata: metadata, asset: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            basis: PositionBasis(
                quantity: ExactDecimal(quantity), cost: cost.map { try Money($0, currency: .usd) },
                asOf: date()))
    }
}

extension CapitalCalculationFixture {
    static func debtEvent(
        _ metadata: RecordMetadata, amount: String, on date: FinancialDate,
        outgoing: Bool = true
    ) throws -> LedgerEvent {
        let account = try Account(metadata: metadata, name: "Cash", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata,
            account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: metadata, purpose: .debtPrincipal, amount: money)
        let movement = try AccountMovement(
            metadata: metadata,
            component: ScopedReference(spaceID: metadata.spaceID, id: component.id), unit: unit,
            amount: outgoing ? money.negated() : money)
        return try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }
    static func payment(
        _ metadata: RecordMetadata, debt: Debt, event: LedgerEvent,
        amount: String
    ) throws -> DatedDebtSettlement {
        let component = event.components[0]
        let money = try Money(amount, currency: .usd)
        let settlement = try DebtSettlement(
            metadata: metadata,
            debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            kind: .payment(ScopedReference(spaceID: metadata.spaceID, id: component.id)),
            amounts: DebtSettlementAmounts(
                principal: money, interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd), actualMoney: money))
        return DatedDebtSettlement(settlement, date: event.dates.financialDate)
    }
}

extension CapitalCalculationFixture {
    static func assetEvent(
        _ metadata: RecordMetadata, gross: String, fees: String = "0", on date: FinancialDate,
        outgoing: Bool = false, unit suppliedUnit: AccountUnit? = nil
    ) throws -> LedgerEvent {
        let unit = try suppliedUnit ?? brokerUnit(metadata).unit
        let principal = try EventComponent(
            metadata: metadata, purpose: .assetPrincipal, amount: Money(gross, currency: .usd))
        var components = [principal]
        let principalMovement = try AccountMovement(
            metadata: metadata,
            component: ScopedReference(spaceID: metadata.spaceID, id: principal.id), unit: unit,
            amount: outgoing ? principal.amount.negated() : principal.amount)
        var movements = [principalMovement]
        let feeMoney = try Money(fees, currency: .usd)
        if feeMoney.isPositive {
            let fee = try EventComponent(metadata: metadata, purpose: .fee, amount: feeMoney)
            components.append(fee)
            movements.append(
                try AccountMovement(
                    metadata: metadata,
                    component: ScopedReference(spaceID: metadata.spaceID, id: fee.id), unit: unit,
                    amount: feeMoney.negated()))
        }
        return try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: date, recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: components, movements: movements))
    }
}

extension CapitalCalculationFixture {
    static func brokerUnit(_ metadata: RecordMetadata) throws -> (account: Account, unit: AccountUnit) {
        let account = try Account(metadata: metadata, name: "Broker", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata,
            account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        return (account, unit)
    }
}

extension CapitalCalculationFixture {
    static func assetRecord(
        _ metadata: RecordMetadata, id: EntityID<Asset> = EntityID(), precision: Int = 8
    ) throws -> Asset {
        try Asset(
            id: id, metadata: metadata,
            definition: AssetDefinition(name: "Share", kind: .share, unitName: "share", quantityPrecision: precision))
    }
}
