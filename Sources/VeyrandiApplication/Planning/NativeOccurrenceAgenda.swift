import Foundation
public import VeyrandiCore

public enum NativeOccurrenceStatus: Hashable, Sendable {
    case planned
    case remaining(Money)
    case approved
    case paid
    case skipped
    case postponed(from: FinancialDate)
    case overdue
}

public struct NativeOccurrencePayment: Hashable, Sendable {
    public let event: EntityID<LedgerEvent>
    public let amount: Money
    public let date: FinancialDate
    public let coverage: EntityID<PaidCoverage>?
}

public struct NativeOccurrence: Hashable, Sendable, Identifiable {
    public let plan: EntityID<RepeatingPayment>
    public let direction: ObligationDirection
    public let key: OccurrenceKey
    public let name: String
    public let dueDate: FinancialDate
    public let amount: Money
    public let isEstimate: Bool
    public let account: ScopedReference<AccountUnit>
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let status: NativeOccurrenceStatus
    public let payments: [NativeOccurrencePayment]
    public let clampedFromDay: Int?
    public let isDue: Bool
    public var slot: FinancialDate { key.slot }
    public var id: String { "\(plan.rawValue.uuidString)-\(slot.year)-\(slot.month)-\(slot.day)" }

    public let unlinked: Money
    public var isIncome: Bool { direction == .receivable }

    public var remaining: Money {
        switch status {
        case .remaining(let amount): amount
        case .approved, .paid: Money(.zero, currency: amount.currency)
        default: amount
        }
    }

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
    public var isIncome: Bool { plan.payment.direction == .receivable }
    public var isOnce: Bool { current.recurrence.terms.effective.start == current.recurrence.terms.effective.end }
}

public struct NativeOccurrenceLinkCandidate: Hashable, Sendable, Identifiable {
    public let event: LedgerEvent
    public let component: EventComponent
    public let free: Money
    public var id: EntityID<LedgerEvent> { event.id }
}

public struct NativeRecordOccurrenceLink: Hashable, Sendable, Identifiable {
    public let occurrence: NativeOccurrence
    public let payment: NativeOccurrencePayment
    public var id: String { occurrence.id }
}

public enum NativeOccurrenceAgenda {
    public static func occurrences(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativeOccurrence] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).flatMap { plan in
            try rows(of: plan, window: window, asOf: asOf, index: index)
        }.sorted {
            $0.dueDate == $1.dueDate
                ? ($0.name == $1.name ? $0.slot < $1.slot : $0.name < $1.name) : $0.dueDate < $1.dueDate
        }
    }

    static func forecastOccurrences(
        in book: LedgerBook, window: FinancialDateRange, asOf: FinancialDate
    ) throws -> [NativeOccurrence] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).flatMap { plan in
            var result = try rows(of: plan, window: window, asOf: asOf, index: index)
            var included = Set(result.map(\.slot))
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                guard !included.contains(occurrence.key.slot),
                    try payments(of: occurrence, in: plan, index: index)
                        .contains(where: { $0.date > asOf && window.contains($0.date) })
                else { continue }
                let day = occurrence.key.slot
                let nominal = try FinancialDateRange(start: day, end: day)
                let selected = try rows(of: plan, nominal: nominal, asOf: asOf, index: index)
                if let row = selected.first(where: { $0.slot == day }) {
                    result.append(row)
                    included.insert(day)
                }
            }
            return result
        }
    }

    public static func rules(in book: LedgerBook, asOf: FinancialDate) throws -> [NativeRepeatingPaymentRow] {
        let index = try RecordIndex(book)
        return try activePlans(in: book).map { plan in
            guard let current = plan.currentTerms
            else { throw DomainValidationError.invalidValue("repeating payment terms") }
            let first = max(
                try asOf.adding(days: -lookBackDays), plan.terms.map(\.recurrence.terms.effective.start).min() ?? asOf)
            let window = try FinancialDateRange(start: min(first, asOf), end: asOf.adding(days: lookAheadDays))
            let next = try rows(of: plan, window: window, asOf: asOf, index: index).first(where: \.isOpen)
            return .init(plan: plan, state: state(of: plan, current: current, asOf: asOf), next: next, current: current)
        }.sorted { $0.name < $1.name }
    }

    public static func linkCandidates(
        for occurrence: NativeOccurrence, in book: LedgerBook
    ) throws -> [NativeOccurrenceLinkCandidate] {
        let plans = book.planning.repeatingPayments
        let used = Set(occurrence.payments.map(\.event))
        var result: [NativeOccurrenceLinkCandidate] = []
        for event in book.events where event.metadata.state.hasFinancialEffect && !used.contains(event.id) {
            guard abs(event.dates.financialDate.days(to: occurrence.dueDate)) <= 45 else { continue }
            for component in event.components
            where component.purpose == occurrence.direction.purpose
                && component.amount.currency == occurrence.amount.currency
            {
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

    public static func payments(
        of event: EntityID<LedgerEvent>, in book: LedgerBook
    ) throws -> [NativeRecordOccurrenceLink] {
        guard let record = book.events.first(where: { $0.id == event }) else { return [] }
        let index = try RecordIndex(book)
        var result: [NativeRecordOccurrenceLink] = []
        for plan in try activePlans(in: book) {
            for occurrence in plan.occurrences where occurrence.metadata.state.hasFinancialEffect {
                let window = try FinancialDateRange(start: occurrence.key.slot, end: occurrence.key.slot)
                let rows = try rows(of: plan, nominal: window, asOf: record.dates.financialDate, index: index)
                for row in rows where row.slot == occurrence.key.slot {
                    if let payment = row.payments.first(where: { $0.event == event }) {
                        result.append(.init(occurrence: row, payment: payment))
                    }
                }
            }
        }
        return result.sorted { $0.occurrence.slot < $1.occurrence.slot }
    }

    public static func occurrence(
        plan id: EntityID<RepeatingPayment>, slot: FinancialDate, in book: LedgerBook, asOf: FinancialDate
    ) throws -> NativeOccurrence? {
        guard let plan = try activePlans(in: book).first(where: { $0.payment.id == id }) else { return nil }
        let window = try FinancialDateRange(start: slot, end: slot)
        return try rows(of: plan, nominal: window, asOf: asOf, index: try RecordIndex(book))
            .first { $0.slot == slot }
    }

    private static let lookBackDays = 400
    private static let lookAheadDays = 800

    private static func activePlans(in book: LedgerBook) throws -> [RepeatingPaymentPlan] {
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

    private static func pauses(of plan: RepeatingPaymentPlan) -> [FinancialDateRange] {
        let sorted = plan.terms.flatMap(\.recurrence.terms.pauses)
            .filter { pause in plan.payment.lastDay.map { pause.start <= $0 } ?? true }
            .sorted { $0.start < $1.start }
        var result: [FinancialDateRange] = []
        for pause in sorted {
            if let last = result.last, last.end.days(to: pause.start) <= 1,
                let joined = FinancialDateRange(checkedStart: last.start, end: max(last.end, pause.end))
            {
                result[result.count - 1] = joined
            } else {
                result.append(pause)
            }
        }
        return result
    }

    private static func rows(
        of plan: RepeatingPaymentPlan, window: FinancialDateRange, asOf: FinancialDate, index: RecordIndex
    ) throws -> [NativeOccurrence] {
        let moved = plan.overrides.compactMap { value -> FinancialDate? in
            guard let due = value.dueDate, window.contains(due) else { return nil }
            return value.key.slot
        }
        let nominal = try FinancialDateRange(start: min(moved.min() ?? window.start, window.start), end: window.end)
        return try rows(of: plan, nominal: nominal, asOf: asOf, index: index)
            .filter { window.contains($0.dueDate) }
    }

    static func rows(
        of plan: RepeatingPaymentPlan, nominal: FinancialDateRange, asOf: FinancialDate, index: RecordIndex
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
        let scheduled = recurrence.effective.contains(slot.key.slot)
        let paused = recurrence.pauses.contains { $0.contains(slot.key.slot) }
        guard !payments.isEmpty || (scheduled && !paused) else { return nil }
        let override = plan.overrides.first { $0.key.slot == slot.key.slot }
        let obligation = occurrence.flatMap { value -> Obligation? in
            guard case .obligation(let reference) = value.outcome else { return nil }
            return plan.obligations.first { $0.id == reference.id }
        }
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
            plan: plan.payment.id, direction: plan.payment.direction, key: slot.key, name: plan.rule.name, dueDate: due,
            amount: amount, isEstimate: terms.isEstimate, account: terms.account, category: terms.category,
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
                let component = event.components.first(where: { $0.purpose == plan.payment.direction.purpose })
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

    struct RecordIndex {
        let liveEvents: [EntityID<LedgerEvent>: LedgerEvent]
        let owners: [EntityID<EventComponent>: LedgerEvent]
        let paid: [EntityID<PaidCoverage>: Money]

        init(_ book: LedgerBook, for plan: RepeatingPaymentPlan? = nil) throws {
            if plan?.occurrences.isEmpty == true {
                liveEvents = [:]; owners = [:]; paid = [:]
                return
            }
            let live = book.events.filter { $0.metadata.state.hasFinancialEffect }
            liveEvents = Dictionary(live.map { ($0.id, $0) }) { first, _ in first }
            owners = Dictionary(live.flatMap { event in event.components.map { ($0.id, event) } }) { first, _ in first }
            paid = try RepeatingPaymentPlan.paidCoverage(in: book.planning.repeatingPayments, events: book.events)
        }
    }
}
