import Foundation

public struct LedgerActivityTotal: Hashable, Sendable {
    public let currency: Currency
    public let expenses: Money
    public let refunds: Money
    public let income: Money
    public let netSpending: Money
}

public struct LedgerActivity: Hashable, Sendable {
    public let spaceID: SpaceID
    public let generation: Revision
    public let period: FinancialDateRange
    public let dateBasis: LedgerDateBasis
    public let inputs: [CalculationInputRevision]
    public let totals: [LedgerActivityTotal]
    public let includedEvents: [ScopedReference<LedgerEvent>]
    public let missingDateEvents: [ScopedReference<LedgerEvent>]
    public var isComplete: Bool { missingDateEvents.isEmpty }
}

extension LedgerBook {
    public func activity(
        in period: FinancialDateRange, dateBasis: LedgerDateBasis = .financial
    ) throws -> LedgerActivity {
        var totals: [Currency: LedgerActivityAccumulator] = [:]
        var included: [ScopedReference<LedgerEvent>] = []
        var missing: [ScopedReference<LedgerEvent>] = []
        let ordered = events.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        for event in ordered where event.metadata.state.hasFinancialEffect {
            let reference = ScopedReference<LedgerEvent>(spaceID: spaceID, id: event.id)
            guard let day = event.dates.day(for: dateBasis) else {
                missing.append(reference)
                continue
            }
            guard period.contains(day) else { continue }
            included.append(reference)
            for part in event.components {
                var subtotal = totals[part.amount.currency] ?? LedgerActivityAccumulator(currency: part.amount.currency)
                try subtotal.include(part, movements: event.movements)
                totals[part.amount.currency] = subtotal
            }
        }
        // Every event stays listed, so a trash or restore changes the manifest; each entry carries the selected date.
        let dateName = "\(dateBasis.rawValue)Date"
        let inputs = ordered.map { event in
            CalculationInputRevision(
                reference: EntityPointer(ScopedReference<LedgerEvent>(spaceID: spaceID, id: event.id)),
                revision: event.metadata.revision,
                values: [
                    event.dates.day(for: dateBasis).map { .date(name: dateName, value: $0) }
                        ?? .missing(name: dateName, reason: "event has no \(dateBasis.rawValue) date")
                ])
        }
        return try LedgerActivity(
            spaceID: spaceID, generation: generation, period: period, dateBasis: dateBasis,
            inputs: inputs, totals: totals.values.sorted { $0.currency.code < $1.currency.code }.map { try $0.total() },
            includedEvents: included, missingDateEvents: missing)
    }
}

extension DateRoles {
    func day(for basis: LedgerDateBasis) -> FinancialDate? {
        switch basis {
        case .financial: financialDate
        case .eventLocal: event?.date
        case .bankBooking: bank.booking
        case .bankValue: bank.value
        }
    }
}

private struct LedgerActivityAccumulator {
    let currency: Currency
    var expenses: Money
    var refunds: Money
    var income: Money

    init(currency: Currency) {
        self.currency = currency
        expenses = Money(.zero, currency: currency)
        refunds = expenses
        income = expenses
    }

    mutating func include(_ part: EventComponent, movements: [AccountMovement]) throws {
        switch part.purpose {
        case .expense, .fee, .retainedDeposit: expenses = try expenses.adding(part.amount)
        case .refund: refunds = try refunds.adding(part.amount)
        case .income: income = try income.adding(part.amount)
        case .interest:
            let related = movements.filter { $0.component.id == part.id }
            guard related.allSatisfy({ $0.amount.isPositive }) || related.allSatisfy({ $0.amount.isNegative }) else {
                throw DomainValidationError.invalidValue("mixed interest direction")
            }
            if related.allSatisfy({ $0.amount.isPositive }) {
                income = try income.adding(part.amount)
            } else {
                expenses = try expenses.adding(part.amount)
            }
        default: break
        }
    }

    func total() throws -> LedgerActivityTotal {
        try LedgerActivityTotal(
            currency: currency, expenses: expenses, refunds: refunds, income: income,
            netSpending: expenses.subtracting(refunds))
    }
}

extension LedgerBook {
    public func reconcile(
        unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate, statement: Money,
        dateBasis: LedgerDateBasis = .financial, at instant: Date = Date()
    ) throws -> Reconciliation {
        guard dateBasis == .financial else {
            throw DomainValidationError.invalidState("incompatible opening date basis")
        }
        let balance = try balance(for: unit, asOf: cutoff)
        guard case .anchored(let ledger) = balance.basis,
            let record = units.first(where: { $0.id == unit.id })
        else { throw DomainValidationError.invalidState("unavailable reconciliation basis") }
        let basis = try ReconciliationBasis(unit: record, cutoff: cutoff, statement: statement, ledger: ledger)
        return try Reconciliation(
            metadata: RecordMetadata(spaceID: spaceID, revision: generation, createdAt: instant), basis: basis)
    }

    public func reconciliationAdjustment(
        _ reconciliation: Reconciliation, at instant: Date = Date()
    ) throws -> LedgerEvent? {
        try reconciliation.metadata.require(spaceID: spaceID)
        guard reconciliation.metadata.revision == generation, reconciliation.basis.dateBasis == .financial else {
            throw DomainValidationError.conflict
        }
        let balance = try balance(for: reconciliation.accountUnit, asOf: reconciliation.cutoff)
        guard balance.basis == .anchored(reconciliation.ledger) else { throw DomainValidationError.conflict }
        let difference = try reconciliation.difference
        guard !difference.isZero else { return nil }
        guard let unit = units.first(where: { $0.id == reconciliation.accountUnit.id }) else {
            throw DomainValidationError.missingReference("reconciliation unit")
        }
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: instant)
        let magnitude = try difference.isNegative ? difference.negated() : difference
        let component = try EventComponent(metadata: metadata, purpose: .reconciliation, amount: magnitude)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: spaceID, id: component.id),
            unit: unit, amount: difference)
        return try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: reconciliation.cutoff, recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }
}
