import CostOfLifeCore
import Foundation

struct FinancialEngineFixture {
    let metadata: RecordMetadata
    let account: Account
    let unit: AccountUnit
    let opening: AccountOpening
    let day: FinancialDate
    let basis: CalculationReadBasis
    let book: LedgerBook

    init() throws {
        let space = SpaceID()
        metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0))
        account = try Account(metadata: metadata, name: "Received cash", type: .bank)
        unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        day = try FinancialDate(year: 2026, month: 10, day: 1)
        opening = try AccountOpening(metadata: metadata, unit: unit, amount: Money("1000", currency: .usd), date: day)
        basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: AccessRevision(spaceID: space, generation: .initial))
        book = try LedgerBook(spaceID: space, accounts: [account], units: [unit], openings: [opening])
    }

    var reference: ScopedReference<AccountUnit> { .init(spaceID: metadata.spaceID, id: unit.id) }

    func expense(_ amount: String, on date: FinancialDate? = nil) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: metadata.spaceID, id: component.id),
            unit: unit, amount: money.negated())
        let content = LedgerEventContent(components: [component], movements: [movement])
        return try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: date ?? day, recordedAt: metadata.createdAt),
            content: content)
    }

    func read(ledger: LedgerBook? = nil) throws -> FinancialEngineRead {
        let current = ledger ?? book
        let currentBasis = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: current.generation, accessRevision: basis.accessRevision)
        return try FinancialEngineRead(ledger: current, basis: currentBasis)
    }
}
