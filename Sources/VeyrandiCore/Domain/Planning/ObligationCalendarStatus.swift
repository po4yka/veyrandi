import Foundation

public struct ObligationSettlement: Hashable, Sendable {
    public let waived: Money?
    public let cancelled: Money?
    public let disputed: Money?

    public init(waived: Money? = nil, cancelled: Money? = nil, disputed: Money? = nil) {
        self.waived = waived
        self.cancelled = cancelled
        self.disputed = disputed
    }

    /// A dispute is tracked apart from settlement. It may cover any part of the standing claim,
    /// which is the due amount less the waived and cancelled amounts, whether paid or still open.
    func requireDisputeFits(due: Money) throws {
        guard let disputed else { return }
        try disputed.require(currency: due.currency)
        try PlanningValidation.nonnegative(disputed)
        let claim = try due.subtracting(waived ?? Money(.zero, currency: due.currency))
            .subtracting(cancelled ?? Money(.zero, currency: due.currency))
        guard disputed.amount <= claim.amount else { throw DomainValidationError.outOfRange("disputed obligation") }
    }
}

/// The actual side of coverage: the amount each actual component offers and the financial date of its event.
public struct CalendarActuals: Hashable, Sendable {
    public let available: [ScopedReference<EventComponent>: Money]
    public let dates: [ScopedReference<EventComponent>: FinancialDate]
    /// The components of records without financial effect. Coverage of one of them pays nothing and is reported;
    /// such a component is not in `available`.
    public let removed: Set<ScopedReference<EventComponent>>

    public init(
        available: [ScopedReference<EventComponent>: Money], dates: [ScopedReference<EventComponent>: FinancialDate],
        removed: Set<ScopedReference<EventComponent>> = []
    ) {
        self.available = available.filter { !removed.contains($0.key) }
        self.dates = dates
        self.removed = removed
    }

    public static let none = CalendarActuals(available: [:], dates: [:])
}

public enum ObligationCalendarStatus: String, Hashable, Sendable {
    case unpaid, partial, paid, waived, cancelled, settled, inactive
}

public struct ObligationCalendarItem: Hashable, Sendable {
    public let obligation: ScopedReference<Obligation>
    public let direction: ObligationDirection
    public let dueDate: FinancialDate
    public let due: Money
    public let paid: Money
    public let remaining: Money
    public let waived: Money
    public let cancelled: Money
    public let disputed: Money
    public let overdue: Money
    public let status: ObligationCalendarStatus
    /// The coverage of this obligation that does not count, because its record was removed or corrected below
    /// the total of its coverage. Show each as a gap; the amount stays to pay.
    public var inactiveCoverage: [EntityID<PaidCoverage>] = []
}

extension ObligationCalendar {
    /// Coverage counts as paid only when its actual is dated on or before `asOf`.
    /// All supplied coverage still has to fit the available actual amounts.
    public static func status(
        obligation: Obligation, coverage: [PaidCoverage],
        actuals: CalendarActuals,
        settlement: ObligationSettlement = .init(), asOf: FinancialDate
    ) throws -> ObligationCalendarItem {
        let zero = Money(.zero, currency: obligation.terms.due.currency)
        let supplied = coverage
        for item in coverage { try item.metadata.require(spaceID: obligation.metadata.spaceID) }
        for (reference, amount) in actuals.available {
            try reference.require(spaceID: obligation.metadata.spaceID)
            try PlanningValidation.nonnegative(amount)
        }
        // A removed record, or a record corrected below the total of its coverage, pays nothing. Coverage of a
        // record that does not exist is still an error.
        let inactive = try CoverageValidation.inactiveCoverage(coverage, actuals: actuals)
        let coverage = coverage.filter { !inactive.contains($0.id) }
        try CoverageValidation.validateActualCoverage(coverage, available: actuals.available)
        let selected = try coverage.filter { $0.obligation.id == obligation.id }.filter { item in
            guard item.metadata.state.hasFinancialEffect else { return false }
            guard let date = actuals.dates[item.actualComponent] else {
                throw DomainValidationError.missingReference("actual coverage date")
            }
            return date <= asOf
        }
        let waived = settlement.waived ?? zero
        let cancelled = settlement.cancelled ?? zero
        let disputed = settlement.disputed ?? zero
        for value in [waived, cancelled, disputed] {
            try PlanningValidation.nonnegative(value)
            guard value.currency == zero.currency else { throw DomainValidationError.currencyMismatch }
        }
        if !obligation.metadata.state.hasFinancialEffect {
            return ObligationCalendarItem(
                obligation: ScopedReference(spaceID: obligation.metadata.spaceID, id: obligation.id),
                direction: obligation.terms.direction, dueDate: obligation.terms.dueDate,
                due: obligation.terms.due, paid: zero, remaining: zero, waived: zero, cancelled: zero,
                disputed: zero, overdue: zero, status: .inactive)
        }
        let unused = inactive.filter { id in supplied.contains { $0.id == id && $0.obligation.id == obligation.id } }
            .sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
        let remaining = try obligation.remaining(after: selected, waived: waived, cancelled: cancelled)
        let paid = try obligation.terms.due.subtracting(remaining).subtracting(waived).subtracting(cancelled)
        try settlement.requireDisputeFits(due: obligation.terms.due)
        let state = settlementStatus(
            due: obligation.terms.due, paid: paid, remaining: remaining, waived: waived, cancelled: cancelled)
        return ObligationCalendarItem(
            obligation: ScopedReference(spaceID: obligation.metadata.spaceID, id: obligation.id),
            direction: obligation.terms.direction, dueDate: obligation.terms.dueDate,
            due: obligation.terms.due, paid: paid, remaining: remaining,
            waived: waived, cancelled: cancelled, disputed: disputed,
            overdue: obligation.terms.dueDate < asOf ? remaining : zero, status: state, inactiveCoverage: unused)
    }
    static func settlementStatus(
        due: Money, paid: Money, remaining: Money, waived: Money, cancelled: Money
    ) -> ObligationCalendarStatus {
        if !remaining.amount.isZero {
            return paid.amount.isZero && waived.amount.isZero && cancelled.amount.isZero ? .unpaid : .partial
        }
        if paid == due { return .paid }
        if waived == due { return .waived }
        if cancelled == due { return .cancelled }
        return .settled
    }

}
