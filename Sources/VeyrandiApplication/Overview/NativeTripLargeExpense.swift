public import Foundation
public import VeyrandiCore

public struct NativeTripLargeExpense: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let amount: Money
    public let isEven: Bool
    public let before: NativeTripDay
    public let todayOnly: NativeTripDay
    public let evenly: NativeTripDay

    static func even(
        _ trip: NativeOverviewTrip, before: ExactRational, during: [UUID: ExactRational]
    ) throws -> [UUID: ExactRational] {
        let chosen = during.filter { trip.evenExpenseIDs.contains($0.key) && $0.value.isPositive }
        let capacity = try ExactRational(trip.definition.budget.amount).subtracting(before)
        return try sum(chosen).compared(to: capacity) == .orderedDescending ? [:] : chosen
    }

    static func sum(_ values: [UUID: ExactRational]) throws -> ExactRational {
        try values.values.reduce(.zero) { try $0.adding($1) }
    }

    static func nettingRefunds(
        _ during: [UUID: ExactRational], in events: [LedgerEvent]
    ) throws -> [UUID: ExactRational] {
        var purchases: [EntityID<EventComponent>: UUID] = [:]
        for event in events where during[event.id.rawValue] != nil {
            for component in event.components where component.purpose == .expense {
                purchases[component.id] = event.id.rawValue
            }
        }
        var result = during
        for event in events {
            let id = event.id.rawValue
            guard let refund = during[id], refund.isNegative else { continue }
            let links = event.content.annotations.refundLinks.filter { $0.metadata.state.hasFinancialEffect }
            let sources: Set<UUID?> =
                links.isEmpty
                ? [event.content.annotations.settles?.id.rawValue]
                : Set(links.map { link in link.purchase.flatMap { purchases[$0.id] } })
            guard sources.count == 1, let source = sources.first ?? nil, source != id, let cost = result[source]
            else { continue }
            result[source] = try cost.adding(refund)
            result[id] = nil
        }
        return result
    }

    static func read(
        trip: NativeOverviewTrip, on day: FinancialDate, before: ExactRational, during: [UUID: ExactRational]
    ) throws -> [Self] {
        let budget = trip.definition.budget
        let total = try sum(during)
        let chosen = try Self.even(trip, before: before, during: during)
        let even = try sum(chosen)
        let share = try DailyAllowance.evaluate(
            capacity: .init(
                value: ExactRational(budget.amount).subtracting(before).subtracting(even),
                unit: .money(budget.currency)), today: day, period: trip.definition.dates)
        guard let allowance = share.allowance else { return [] }
        let found = try during.compactMap { id, value -> Self? in
            let isEven = chosen[id] != nil
            guard value.isPositive, try isEven || value.compared(to: allowance.value) == .orderedDescending
            else { return nil }
            let others = try isEven ? even.subtracting(value) : even
            func amounts(during: ExactRational, even: ExactRational) throws -> NativeTripDay? {
                try NativeTripDay.calculate(trip: trip, on: day, before: before, during: during, even: even)
            }
            guard let prior = try amounts(during: total.subtracting(value), even: others),
                let todayOnly = try amounts(during: total, even: others),
                let evenly = try amounts(during: total, even: others.adding(value)),
                todayOnly != evenly, todayOnly.later?.isPositive == true
            else { return nil }
            let amount = try MoneyCalculations.quantize(
                .init(value: value, unit: .money(budget.currency)), using: .init(scale: budget.currency.minorUnits))
            return .init(
                id: id, amount: amount.money, isEven: isEven, before: prior, todayOnly: todayOnly, evenly: evenly)
        }
        return found.sorted {
            $0.amount.amount == $1.amount.amount
                ? $0.id.uuidString < $1.id.uuidString : $0.amount.amount > $1.amount.amount
        }
    }
}

extension NativeOverviewTrip {
    public func countingIfAvailable(_ expense: UUID, evenly: Bool) -> NativeOverviewTrip? {
        do {
            return try with(
                evenExpenseIDs: evenly ? evenExpenseIDs.union([expense]) : evenExpenseIDs.subtracting([expense]))
        } catch { return nil }
    }
}
