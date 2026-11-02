import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Synthetic data for system surface tests. A EUR account "Bank" (EUR 5000.00) and a USD account "Dollars"
/// (USD 1000.00) open on 1 August 2026. September 2026 has expenses of EUR 40.00 on the 5th, EUR 10.50 on the
/// 8th, EUR 20.00 on the 9th, and EUR 30.00 on the 22nd, and income of EUR 1000.00 on the 10th. Today is
/// Thursday 24 September 2026. The plan order of the budgets is a trashed expense-limit budget,
/// "Food" with a EUR 500.00 limit, and a second expense-limit budget.
struct SystemSurfaceFixture {
    let pace: NativeBudgetPaceFixture
    let principal = EntityID<LocalIdentity>()
    let food: BudgetPlan
    let budgets: [BudgetPlan]

    init() throws {
        pace = try NativeBudgetPaceFixture()
        food = try pace.plan(limit: "500")
        budgets = [try pace.inactivePlan(limit: "100"), food, try pace.plan(limit: "50")]
    }

    var space: SpaceID { pace.space }
    var today: FinancialDate { get throws { try day(9, 24) } }
    var now: Date { Date(timeIntervalSince1970: 1_790_251_200) }

    func day(_ month: Int, _ day: Int) throws -> FinancialDate { try pace.day(month, day) }

    /// A September event of EUR `amount` on the account "Bank".
    func event(
        _ amount: String, _ month: Int, _ day: Int, purpose: ComponentPurpose = .expense, note: String? = nil,
        dollars: Bool = false
    ) throws -> LedgerEvent {
        let unit = dollars ? pace.dollarUnit : pace.unit
        let money = try Money(amount, currency: unit.currency)
        let component = try EventComponent(metadata: pace.metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: pace.metadata, component: .init(spaceID: space, id: component.id), unit: unit,
            amount: purpose == .income ? money : money.negated())
        return try LedgerEvent(
            metadata: pace.metadata, dates: .init(financialDate: self.day(month, day), recordedAt: pace.instant),
            content: .init(components: [component], movements: [movement], annotations: .init(note: note)))
    }

    func monthEvents() throws -> [LedgerEvent] {
        [
            try event("40", 9, 5), try event("10.50", 9, 8), try event("20", 9, 9),
            try event("1000", 9, 10, purpose: .income), try event("30", 9, 22),
        ]
    }

    func read(_ events: [LedgerEvent]) throws -> FinancialEngineRead {
        let opened = try day(8, 1)
        let openings = [
            try AccountOpening(
                metadata: pace.metadata, unit: pace.unit, amount: Money("5000", currency: .eur), date: opened),
            try AccountOpening(
                metadata: pace.metadata, unit: pace.dollarUnit, amount: Money("1000", currency: .usd), date: opened),
        ]
        let book = try LedgerBook(
            spaceID: space, accounts: [pace.account, pace.dollarAccount], units: [pace.unit, pace.dollarUnit],
            openings: openings, events: events, planning: .init(budgets: budgets))
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: space, principal: principal, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
    }

    /// A manual USD to EUR rate of 0.9 that is dated 20 September 2026.
    func dollarRate() throws -> NativeManualRateFact {
        try NativeManualRateFact(
            basis: ExchangeRateBasis(
                pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
                provenance: .init(source: "Manual", date: day(9, 20), observedAt: pace.instant, manualOverride: true)))
    }

    func trip(
        _ name: String, from start: FinancialDate, to end: FinancialDate, closed: Bool = false
    ) throws -> NativeOverviewTrip {
        try NativeOverviewTrip(
            definition: .init(
                name: name, kind: .trip, dates: .init(start: start, end: end), budget: Money("900", currency: .eur)),
            isClosed: closed)
    }

    func input(
        events: [LedgerEvent]? = nil, rates: [NativeManualRateFact] = [], trips: [NativeOverviewTrip] = [],
        reporting: Currency? = .eur, hidden: Bool = false, locked: Bool = false
    ) throws -> SystemSurfaceSnapshotBuilder.Input {
        let read = try read(events ?? monthEvents())
        let overview = try NativeOverviewState(
            scope: .init(ownerID: principal, spaceID: space), trips: trips)
        return try .init(
            read: read, spaceName: "Home", currency: .init(reportingCurrency: reporting, facts: rates),
            overview: overview, today: today, firstWeekday: 2, timeZone: .gmt, now: now, localeIdentifier: "en",
            amountsHidden: hidden, appLocked: locked, lockScreenOutput: .generic)
    }

    func content(_ input: SystemSurfaceSnapshotBuilder.Input) throws -> SystemSurfaceContent? {
        try SystemSurfaceSnapshotBuilder.content(input)
    }

    func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }
}
