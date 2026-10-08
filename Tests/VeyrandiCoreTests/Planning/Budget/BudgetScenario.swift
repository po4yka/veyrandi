import Foundation
import VeyrandiCore

/// Builds an expense-limit budget with day-offset periods for budget engine tests.
struct BudgetScenario {
    let fixture: FinancialEngineFixture
    let budget: Budget
    let reference: ScopedReference<Budget>
    var periods: [BudgetPeriod] = []
    var events: [LedgerEvent] = []
    var catalog = LedgerCatalog()
    var rates: [ExchangeRateBasis] = []
    var extraAccounts: [Account] = []
    var extraUnits: [AccountUnit] = []
    var extraOpenings: [AccountOpening] = []
    var cutoffOffset = 0

    init(mode: BudgetMode = .expenseLimit) throws {
        fixture = try FinancialEngineFixture()
        budget = try Budget(
            metadata: fixture.metadata, definition: .init(name: "Food", mode: mode, currency: .usd))
        reference = .init(spaceID: fixture.metadata.spaceID, id: budget.id)
    }

    /// Adds a period from `start` to `end` days after the fixture day.
    @discardableResult
    mutating func addPeriod(
        _ start: Int, _ end: Int, limit: String? = nil, rollover: BudgetRollover? = nil,
        state: LifecycleState = .active, closed: Bool = false
    ) throws -> BudgetPeriod {
        let period = try BudgetPeriod(
            metadata: metadata(state), budget: reference,
            definition: .init(
                dates: .init(start: fixture.day.adding(days: start), end: fixture.day.adding(days: end)),
                limit: limit.map { try Money($0, currency: .usd) }, rollover: rollover ?? BudgetRollover(),
                closedSnapshot: closed ? .init(spaceID: fixture.metadata.spaceID, id: EntityID()) : nil))
        periods.append(period)
        return period
    }

    /// Adds an account with one unit and an opening balance.
    mutating func addUnit(currency: Currency = .usd) throws -> AccountUnit {
        let account = try Account(metadata: fixture.metadata, name: "Extra \(extraUnits.count)", type: .bank)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: currency)
        extraAccounts.append(account)
        extraUnits.append(unit)
        extraOpenings.append(
            try AccountOpening(
                metadata: fixture.metadata, unit: unit, amount: Money("1000", currency: currency), date: fixture.day))
        return unit
    }

    /// Builds one event with one component and one movement on `unit`, `day` days after the fixture day.
    func event(
        _ purpose: ComponentPurpose, _ amount: String, unit: AccountUnit? = nil, outgoing: Bool = true, day: Int = 0
    ) throws -> LedgerEvent {
        let unit = unit ?? fixture.unit
        let money = try Money(amount, currency: unit.currency)
        let component = try EventComponent(metadata: fixture.metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            unit: unit, amount: outgoing ? money.negated() : money)
        return try LedgerEvent(
            metadata: fixture.metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: day), recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }

    /// Returns `event` with `splits` as its classifications.
    func classified(_ event: LedgerEvent, _ splits: [ClassificationSplit]) throws -> LedgerEvent {
        try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(components: event.components, movements: event.movements, classifications: splits))
    }

    func rule(
        priority: Int = 0, state: LifecycleState = .active, _ selection: BudgetSelection = .init()
    ) throws -> BudgetRule {
        try BudgetRule(metadata: metadata(state), budget: reference, priority: priority, selection: selection)
    }

    /// Returns fixture metadata in `state`.
    func metadata(_ state: LifecycleState) throws -> RecordMetadata {
        try RecordMetadata.fixture(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt, state: state)
    }

    static let trashed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 100))

    func evaluate(
        selection: BudgetCalculationSelection = .init(), retained: BudgetRetainedBasis = .init()
    ) throws -> FinancialCalculationResult<[BudgetPeriodCalculation]> {
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account] + extraAccounts,
            units: [fixture.unit] + extraUnits, openings: [fixture.opening] + extraOpenings, events: events,
            catalog: catalog)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day.adding(days: cutoffOffset), reportingCurrency: .usd,
            rates: rates)
        return try BudgetEngine.evaluate(
            .init(budget: budget, periods: periods, ledger: ledger, selection: selection, retained: retained),
            context: context, current: fixture.basis)
    }
}
