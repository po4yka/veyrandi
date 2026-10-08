import Foundation
import Testing
import VeyrandiCore

/// A synthetic ledger for cash retention tests. Days count from 2026-01-01.
struct CashRetentionBook {
    let space = SpaceID()
    let basis: CalculationReadBasis
    let day: FinancialDate
    var accounts: [Account] = []
    var units: [AccountUnit] = []
    var openings: [AccountOpening] = []
    var events: [LedgerEvent] = []
    /// Events moved to trash through a real command when the ledger is built, so the trash records stay consistent.
    var trashedEvents: [EntityID<LedgerEvent>] = []

    init() throws {
        day = try FinancialDate(year: 2026, month: 1, day: 1)
        basis = try CalculationReadBasis(
            spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: AccessRevision(spaceID: space, generation: .initial))
    }

    func metadata(at seconds: TimeInterval = 0, state: LifecycleState = .active) throws -> RecordMetadata {
        try RecordMetadata.fixture(spaceID: space, createdAt: Date(timeIntervalSince1970: seconds), state: state)
    }

    func date(_ offset: Int) throws -> FinancialDate { try day.adding(days: offset) }

    /// Adds an account with one unit and, when `opening` is set, an opening on `openingDay`.
    @discardableResult
    mutating func addUnit(
        type: AccountType = .bank, currency: Currency = .usd, opening: String? = "0", openingDay: Int = 0,
        accountState: LifecycleState = .active, unitState: LifecycleState = .active,
        openingState: LifecycleState = .active, inclusion: AccountInclusionPolicy? = nil
    ) throws -> AccountUnit {
        let account = try Account(
            metadata: metadata(state: accountState), name: "Account", type: type, inclusion: inclusion)
        let unit = try AccountUnit(
            metadata: metadata(state: unitState), account: .init(spaceID: space, id: account.id), currency: currency)
        accounts.append(account)
        units.append(unit)
        if let opening {
            try openings.append(
                AccountOpening(
                    metadata: metadata(state: openingState), unit: unit,
                    amount: Money(opening, currency: currency), date: date(openingDay)))
        }
        return unit
    }

    /// One component with one movement. `amount` is signed: positive receives, negative spends.
    func event(
        _ purpose: ComponentPurpose, _ amount: String, unit: AccountUnit, day offset: Int,
        recorded seconds: TimeInterval = 0, id: UUID = UUID(), movementID: UUID = UUID(),
        state: LifecycleState = .active
    ) throws -> LedgerEvent {
        let meta = try metadata(state: state)
        let money = try Money(amount, currency: unit.currency)
        let component = try EventComponent(
            metadata: meta, purpose: purpose, amount: money.isNegative ? money.negated() : money)
        let movement = try AccountMovement(
            id: EntityID(movementID), metadata: meta, component: .init(spaceID: space, id: component.id),
            unit: unit, amount: money)
        return try LedgerEvent(
            id: EntityID(id), metadata: meta,
            dates: DateRoles(financialDate: date(offset), recordedAt: Date(timeIntervalSince1970: seconds)),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }

    /// A principal transfer in one currency. Legs are signed amounts per unit and must sum to zero.
    func transfer(
        _ legs: [(unit: AccountUnit, amount: String, id: UUID)], day offset: Int, recorded seconds: TimeInterval = 0,
        id: UUID = UUID(), state: LifecycleState = .active
    ) throws -> LedgerEvent {
        let meta = try metadata(state: state)
        let currency = try #require(legs.first).unit.currency
        let moneys = try legs.map { try Money($0.amount, currency: currency) }
        let received = try moneys.filter(\.isPositive).reduce(Money("0", currency: currency)) { try $0.adding($1) }
        let component = try EventComponent(metadata: meta, purpose: .transferPrincipal, amount: received)
        let movements = try zip(legs, moneys).map {
            try AccountMovement(
                id: EntityID($0.id), metadata: meta, component: .init(spaceID: space, id: component.id),
                unit: $0.unit, amount: $1)
        }
        return try LedgerEvent(
            id: EntityID(id), metadata: meta,
            dates: DateRoles(financialDate: date(offset), recordedAt: Date(timeIntervalSince1970: seconds)),
            content: LedgerEventContent(components: [component], movements: movements))
    }

    func evaluate(
        window: ClosedRange<Int>, cutoff: Int? = nil,
        request: ((FinancialDateRange) throws -> CashRetentionRequest)? =
            nil
    ) throws -> FinancialCalculationResult<CashRetentionResult> {
        var ledger = try LedgerBook(
            spaceID: space, accounts: accounts, units: units, openings: openings, events: events)
        if !trashedEvents.isEmpty {
            let command = try LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "trash-events",
                    expectedRevisions: trashedEvents.map {
                        .init(target: .event(.init(spaceID: space, id: $0)), revision: .initial)
                    }),
                operations: [.trashEvents(Set(trashedEvents))], authorDeviceID: UUID())
            ledger = try ledger.applying(command, at: Date(timeIntervalSince1970: 10)).book
        }
        let basis = try CalculationReadBasis(
            spaceID: space, principal: self.basis.principal, storeID: self.basis.storeID,
            storeGeneration: ledger.generation,
            accessRevision: self.basis.accessRevision)
        let context = try FinancialCalculationContext(
            basis: basis, cutoff: date(cutoff ?? window.upperBound), reportingCurrency: .usd)
        let range = try FinancialDateRange(start: date(window.lowerBound), end: date(window.upperBound))
        return try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: ledger), current: basis,
            request: request?(range) ?? CashRetentionRequest(window: range))
    }
}

extension ExactRational {
    static func decimal(_ value: String) throws -> ExactRational { try ExactRational(ExactDecimal(value)) }
}
