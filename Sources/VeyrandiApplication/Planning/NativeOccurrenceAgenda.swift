import Foundation
public import VeyrandiCore

/// What the user sees for one payment of a repeating rule. The order of checks in `NativeOccurrenceAgenda` decides
/// which status wins: a record always wins over a skip, a new date or an overdue day.
public enum NativeOccurrenceStatus: Hashable, Sendable {
    case planned
    case remaining(Money)
    case approved
    case paid
    case skipped
    case postponed(from: FinancialDate)
    case overdue
}

/// One record that pays an occurrence. An approved record has no link to remove.
public struct NativeOccurrencePayment: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public let amount: Money
    public let date: FinancialDate
    public let coverage: EntityID<PaidCoverage>?
}

public struct NativeOccurrence: Hashable, Sendable, Identifiable {
    public let plan: EntityID<RepeatingPayment>
    public let key: OccurrenceKey
    public let name: String
    public let dueDate: FinancialDate
    public let amount: Money
    public let isEstimate: Bool
    public let account: ScopedReference<AccountUnit>
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let status: NativeOccurrenceStatus
    public let payments: [NativeOccurrencePayment]
    /// The intended day of a monthly rule when the month is too short and the due date moved to its last day.
    public let clampedFromDay: Int?
    public let isDue: Bool
    public var slot: FinancialDate { key.slot }
    public var id: String { "\(plan.rawValue.uuidString)-\(slot.year)-\(slot.month)-\(slot.day)" }

    /// The amount that no record covers, including records dated after the cutoff.
    public let unlinked: Money

    /// The amount unpaid as of the cutoff.
    public var remaining: Money {
        switch status {
        case .remaining(let amount): amount
        case .approved, .paid: Money(.zero, currency: amount.currency)
        default: amount
        }
    }

    /// True while the payment still needs a record. A skipped payment needs none.
    public var isOpen: Bool {
        switch status {
        case .planned, .remaining, .postponed, .overdue: true
        case .approved, .paid, .skipped: false
        }
    }
}

public enum NativeRepeatingPaymentState: Hashable, Sendable {
    case active
    case pausedSince(FinancialDate)
    case paused(until: FinancialDate)
    case pausesFrom(FinancialDate)
    case ending(after: FinancialDate)
    case ended(FinancialDate)
}

public struct NativeRepeatingPaymentRow: Hashable, Sendable, Identifiable {
    public let plan: RepeatingPaymentPlan
    public let state: NativeRepeatingPaymentState
    public let next: NativeOccurrence?
    public let current: RepeatingPaymentTerms
    public var id: EntityID<RepeatingPayment> { plan.payment.id }
    public var name: String { plan.rule.name }
    /// A planned payment: its current terms hold one date.
    public var isOnce: Bool { current.recurrence.terms.effective.start == current.recurrence.terms.effective.end }
}

public struct NativeOccurrenceLinkCandidate: Hashable, Sendable, Identifiable {
    public let event: LedgerEvent
    public let component: EventComponent
    /// The part of the record that no occurrence uses.
    public let free: Money
    public var id: EntityID<LedgerEvent> { event.id }
}

public struct NativeRecordOccurrenceLink: Hashable, Sendable, Identifiable {
    public let occurrence: NativeOccurrence
    public let payment: NativeOccurrencePayment
    public var id: String { occurrence.id }
}

/// The one read of payments that a rule plans. The Planning block and the calendar Planned view read from here.
public enum NativeOccurrenceAgenda {
    /// The payments whose due date lies in the window, in due-date order, with paid and skipped payments included.
    /// A filter on `isOpen` gives what is still to pay. A payment that was postponed into the window is in the
    /// result; one postponed out of the window is not.
    public static func occurrences(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativeOccurrence] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).flatMap { plan in
            try rows(of: plan, window: window, asOf: asOf, index: index, book: book)
        }.sorted {
            $0.dueDate == $1.dueDate
                ? ($0.name == $1.name ? $0.slot < $1.slot : $0.name < $1.name) : $0.dueDate < $1.dueDate
        }
    }

    /// Includes bills due outside the window when a future linked record moves cash inside it.
    static func forecastOccurrences(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativeOccurrence] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).flatMap { plan in
            var result = try rows(of: plan, window: window, asOf: asOf, index: index, book: book)
            var included = Set(result.map(\.slot))
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                guard !included.contains(occurrence.key.slot),
                    try payments(of: occurrence, in: plan, index: index)
                        .contains(where: { $0.date > asOf && window.contains($0.date) })
                else { continue }
                let day = occurrence.key.slot
                let nominal = try FinancialDateRange(start: day, end: day)
                let selected = try rows(of: plan, nominal: nominal, asOf: asOf, index: index, book: book)
                if let row = selected.first(where: { $0.slot == day }) {
                    result.append(row)
                    included.insert(day)
                }
            }
            return result
        }
    }

    /// One row for each rule: its state and the first payment that still needs a record.
    public static func rules(in book: LedgerBook, asOf: FinancialDate) throws -> [NativeRepeatingPaymentRow] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).map { plan in
            guard let current = plan.currentTerms
            else { throw DomainValidationError.invalidValue("repeating payment terms") }
            let first = max(
                try asOf.adding(days: -lookBackDays), plan.terms.map(\.recurrence.terms.effective.start).min() ?? asOf)
            let window = try FinancialDateRange(start: min(first, asOf), end: asOf.adding(days: lookAheadDays))
            let next = try rows(of: plan, window: window, asOf: asOf, index: index, book: book).first(where: \.isOpen)
            return .init(plan: plan, state: state(of: plan, current: current, asOf: asOf), next: next, current: current)
        }.sorted { $0.name < $1.name }
    }

    /// Records with the free amount that this payment can use: the same currency, within 45 days of the due date.
    public static func linkCandidates(
        for occurrence: NativeOccurrence, in book: LedgerBook
    ) throws -> [NativeOccurrenceLinkCandidate] {
        let plans = book.planning.repeatingPayments
        let used = Set(occurrence.payments.map(\.event))
        var result: [NativeOccurrenceLinkCandidate] = []
        for event in book.events where event.metadata.state.hasFinancialEffect && !used.contains(event.id) {
            guard abs(event.dates.financialDate.days(to: occurrence.dueDate)) <= 45 else { continue }
            for component in event.components
            where component.purpose == .expense && component.amount.currency == occurrence.amount.currency {
                let free = try component.amount.subtracting(
                    RepeatingPaymentPlan.usedAmount(of: component, event: event, in: plans))
                guard free.amount > .zero else { continue }
                result.append(.init(event: event, component: component, free: free))
                break
            }
        }
        return result.sorted {
            abs($0.event.dates.financialDate.days(to: occurrence.dueDate))
                < abs($1.event.dates.financialDate.days(to: occurrence.dueDate))
        }
    }

    /// The payments that one record pays, for the Plans section of the record page.
    public static func payments(
        of event: EntityID<LedgerEvent>, in book: LedgerBook
    ) throws -> [NativeRecordOccurrenceLink] {
        guard let record = book.events.first(where: { $0.id == event }) else { return [] }
        let index = try RecordIndex(book)
        var result: [NativeRecordOccurrenceLink] = []
        for plan in try activePlans(in: book) {
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                let window = try FinancialDateRange(start: occurrence.key.slot, end: occurrence.key.slot)
                let rows = try rows(
                    of: plan, nominal: window, asOf: record.dates.financialDate, index: index, book: book)
                for row in rows where row.slot == occurrence.key.slot {
                    if let payment = row.payments.first(where: { $0.event == event }) {
                        result.append(.init(occurrence: row, payment: payment))
                    }
                }
            }
        }
        return result.sorted { $0.occurrence.slot < $1.occurrence.slot }
    }

    /// One payment by its key, for a sheet that must stay current after each command.
    public static func occurrence(
        plan id: EntityID<RepeatingPayment>, slot: FinancialDate, in book: LedgerBook, asOf: FinancialDate
    ) throws -> NativeOccurrence? {
        guard let plan = try activePlans(in: book).first(where: { $0.payment.id == id }) else { return nil }
        let window = try FinancialDateRange(start: slot, end: slot)
        return try rows(of: plan, nominal: window, asOf: asOf, index: try RecordIndex(book), book: book)
            .first { $0.slot == slot }
    }

    private static let lookBackDays = 400
    private static let lookAheadDays = 800

    private static func activePlans(in book: LedgerBook) throws -> [RepeatingPaymentPlan] {
        // An archived payment, such as one that Undo import removed, is not shown.
        book.planning.repeatingPayments.filter { $0.payment.metadata.state.isActive }
    }

    private static func state(
        of plan: RepeatingPaymentPlan, current: RepeatingPaymentTerms, asOf: FinancialDate
    ) -> NativeRepeatingPaymentState {
        if let last = plan.payment.lastDay, last < asOf { return .ended(last) }
        let effective = current.recurrence.terms.effective
        for pause in pauses(of: plan) where pause.end >= asOf {
            if pause.start > asOf { return .pausesFrom(pause.start) }
            return pause.end == effective.end && plan.payment.lastDay == nil
                ? .pausedSince(pause.start) : .paused(until: pause.end)
        }
        if let last = plan.payment.lastDay { return .ending(after: last) }
        return .active
    }

    /// One pause can span several terms, so pieces that touch become one range.
    private static func pauses(of plan: RepeatingPaymentPlan) -> [FinancialDateRange] {
        let sorted = plan.terms.flatMap(\.recurrence.terms.pauses)
            .filter { pause in plan.payment.lastDay.map { pause.start <= $0 } ?? true }
            .sorted { $0.start < $1.start }
        var result: [FinancialDateRange] = []
        for pause in sorted {
            if let last = result.last, let next = try? last.end.adding(days: 1), pause.start <= next,
                let joined = try? FinancialDateRange(start: last.start, end: max(last.end, pause.end))
            {
                result[result.count - 1] = joined
            } else {
                result.append(pause)
            }
        }
        return result
    }

    /// The due-date window selects the result. Expansion selects by the nominal slot, so it also starts at the
    /// earliest slot that has been moved into the window.
    private static func rows(
        of plan: RepeatingPaymentPlan, window: FinancialDateRange, asOf: FinancialDate, index: RecordIndex,
        book: LedgerBook
    ) throws -> [NativeOccurrence] {
        let moved = plan.overrides.compactMap { value -> FinancialDate? in
            guard let due = value.dueDate, window.contains(due) else { return nil }
            return value.key.slot
        }
        let nominal = try FinancialDateRange(start: min(moved.min() ?? window.start, window.start), end: window.end)
        return try rows(of: plan, nominal: nominal, asOf: asOf, index: index, book: book)
            .filter { window.contains($0.dueDate) }
    }

    private static func rows(
        of plan: RepeatingPaymentPlan, nominal: FinancialDateRange, asOf: FinancialDate, index: RecordIndex,
        book: LedgerBook
    ) throws -> [NativeOccurrence] {
        let slots = try ObligationCalendar.expand(
            rule: plan.rule, terms: plan.terms.map(\.recurrence), within: nominal,
            context: .init(existing: plan.occurrences, overrides: plan.overrides))
        return try slots.compactMap { slot in
            try row(of: plan, slot: slot, asOf: asOf, index: index)
        }
    }

    private static func row(
        of plan: RepeatingPaymentPlan, slot: CalendarSlot, asOf: FinancialDate, index: RecordIndex
    ) throws -> NativeOccurrence? {
        guard let terms = plan.terms.first(where: { $0.recurrence.terms.id == slot.key.terms.id }) else { return nil }
        let recurrence = terms.recurrence.terms
        let occurrence = plan.occurrences.first {
            $0.metadata.state.hasFinancialEffect && $0.key.slot == slot.key.slot
        }
        let payments = try self.payments(of: occurrence, in: plan, index: index)
        // A slot that the rule stopped generating stays only as a record of what was paid.
        let scheduled = recurrence.effective.contains(slot.key.slot)
        let paused = recurrence.pauses.contains { $0.contains(slot.key.slot) }
        guard !payments.isEmpty || (scheduled && !paused) else { return nil }
        let override = plan.overrides.first { $0.key.slot == slot.key.slot }
        let obligation = occurrence.flatMap { value -> Obligation? in
            guard case .obligation(let reference) = value.outcome else { return nil }
            return plan.obligations.first { $0.id == reference.id }
        }
        // With nothing paid, the payment follows the rule and its changes. The next record updates the obligation.
        let amount =
            payments.isEmpty
            ? override?.amount ?? terms.amount
            : obligation?.terms.due ?? override?.amount ?? terms.amount
        let due = override?.dueDate ?? slot.key.slot
        let effective = payments.filter { $0.date <= asOf }
        let status = try status(
            occurrence: occurrence, override: override, payments: effective, amount: amount, due: due, asOf: asOf)
        let uncovered = try payments.reduce(amount) { try $0.subtracting($1.amount) }
        let unlinked = uncovered.isPositive ? uncovered : Money(.zero, currency: amount.currency)
        return .init(
            plan: plan.payment.id, key: slot.key, name: plan.rule.name, dueDate: due, amount: amount,
            isEstimate: terms.isEstimate, account: terms.account, category: terms.category,
            status: status, payments: payments,
            clampedFromDay: clampedDay(terms: recurrence, slot: slot.key.slot), isDue: due <= asOf,
            unlinked: unlinked)
    }

}

extension NativeOccurrenceAgenda {
    // swiftlint:disable:next function_parameter_count
    private static func status(
        occurrence: Occurrence?, override: CalendarOverride?, payments: [NativeOccurrencePayment], amount: Money,
        due: FinancialDate, asOf: FinancialDate
    ) throws -> NativeOccurrenceStatus {
        if case .actual = occurrence?.outcome, !payments.isEmpty { return .approved }
        var paid = Money(.zero, currency: amount.currency)
        for payment in payments { paid = try paid.adding(payment.amount) }
        if !payments.isEmpty {
            return paid.amount >= amount.amount ? .paid : .remaining(try amount.subtracting(paid))
        }
        if override?.skipped == true { return .skipped }
        if due < asOf { return .overdue }
        if let moved = override?.dueDate, let slot = override?.key.slot, moved != slot { return .postponed(from: slot) }
        return .planned
    }

    private static func payments(
        of occurrence: Occurrence?, in plan: RepeatingPaymentPlan, index: RecordIndex
    ) throws -> [NativeOccurrencePayment] {
        switch occurrence?.outcome {
        case .actual(let reference):
            guard let event = index.liveEvents[reference.id],
                let component = event.components.first(where: { $0.purpose == .expense })
            else { return [] }
            return [
                .init(
                    event: event.id, amount: component.amount, date: event.dates.financialDate, coverage: nil)
            ]
        case .obligation(let reference):
            return plan.coverage.compactMap { link -> NativeOccurrencePayment? in
                guard link.obligation.id == reference.id, let amount = index.paid[link.id],
                    let event = index.owners[link.actualComponent.id]
                else { return nil }
                return .init(event: event.id, amount: amount, date: event.dates.financialDate, coverage: link.id)
            }.sorted { $0.date < $1.date }
        default: return []
        }
    }

    private static func clampedDay(terms: RecurrenceTerms, slot: FinancialDate) -> Int? {
        guard terms.settings.missingDay == .lastValidDay, case .monthly(_, let day) = terms.settings.schedule,
            day > slot.day
        else { return nil }
        return day
    }

    /// Records with financial effect, so a trashed record pays nothing.
    private struct RecordIndex {
        let liveEvents: [EntityID<LedgerEvent>: LedgerEvent]
        let owners: [EntityID<EventComponent>: LedgerEvent]
        let paid: [EntityID<PaidCoverage>: Money]

        init(_ book: LedgerBook) throws {
            let live = book.events.filter { $0.metadata.state.hasFinancialEffect }
            liveEvents = Dictionary(live.map { ($0.id, $0) }) { first, _ in first }
            owners = Dictionary(live.flatMap { event in event.components.map { ($0.id, event) } }) { first, _ in first }
            paid = try RepeatingPaymentPlan.paidCoverage(in: book.planning.repeatingPayments, events: book.events)
        }
    }
}
