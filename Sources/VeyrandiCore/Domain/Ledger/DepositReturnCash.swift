/// The cash of a deposit return that moves another currency. The exact converted shares of one deposit are summed and
/// quantized once, half even at the cash minor unit, so the returns of a whole deposit move exactly the cash it took.
/// Each return records the difference from the cash of the other returns with financial effect. The check runs
/// when a command changes a return, and not on a read, because Trash removes a return with its rounding. A read
/// checks the deposit limits.
public enum DepositReturnCash {
    /// The cash that a return of `share` moves. It is zero or negative when the rounded total adds no cash.
    public static func next(
        _ share: Money, of deposit: LedgerEvent, among events: [LedgerEvent],
        excluding excluded: EntityID<LedgerEvent>? = nil
    ) throws -> Money {
        let source = try exposure(of: deposit)
        try share.require(currency: source.component.amount.currency)
        let currency = source.movement.amount.currency
        guard share.currency != currency else { return share }
        let pair = CurrencyPair(source: share.currency, destination: currency)
        guard
            let rate = try ExchangeSelection.select(
                pair: pair, asOf: deposit.dates.financialDate, rates: deposit.content.conversionRates)
        else { throw DomainValidationError.missingReference("accepted conversion basis") }
        var shares = share
        var cash = Money(.zero, currency: currency)
        let linked = events.filter {
            $0.id != excluded && $0.metadata.state.hasFinancialEffect
                && $0.content.annotations.settles?.id == deposit.id
        }
        for event in linked {
            for part in event.components where part.purpose == .depositReturn {
                let moved = event.movements.filter {
                    $0.component.id == part.id && $0.accountUnit == source.movement.accountUnit
                }
                guard !moved.isEmpty else { continue }
                shares = try shares.adding(part.amount)
                for movement in moved { cash = try cash.adding(movement.amount) }
            }
        }
        let total = try ExactRational(shares.amount).multiplied(by: rate.multiplier)
            .quantized(using: DecimalQuantization(scale: currency.minorUnits)).value
        return try Money(total, currency: currency).subtracting(cash)
    }

    /// A command that changes the money of a foreign return of a deposit states the cash of `next` at the rate of the
    /// deposit, because plan settlements read the rate of the return.
    static func validate(_ value: LedgerEvent, previous: LedgerEvent?, events: [LedgerEvent]) throws {
        guard value.metadata.state.hasFinancialEffect, let reference = value.content.annotations.settles,
            let part = value.components.first(where: { $0.purpose == .depositReturn }),
            value.movements.contains(where: { $0.amount.currency != part.amount.currency })
        else { return }
        let sameMoney =
            previous?.components.map(\.amount) == value.components.map(\.amount)
            && previous?.movements == value.movements
            && previous?.content.annotations.settles == reference
            && previous?.content.conversionRates == value.content.conversionRates
        if sameMoney { return }
        guard let deposit = events.first(where: { $0.id == reference.id && $0.metadata.state.hasFinancialEffect })
        else {
            throw DomainValidationError.invalidState("deposit source")
        }
        let source = try exposure(of: deposit)
        let pair = CurrencyPair(source: part.amount.currency, destination: source.movement.amount.currency)
        let expected = try next(part.amount, of: deposit, among: events, excluding: value.id)
        let own = try ExchangeSelection.select(
            pair: pair, asOf: value.dates.financialDate, rates: value.content.conversionRates)
        let accepted = try ExchangeSelection.select(
            pair: pair, asOf: deposit.dates.financialDate, rates: deposit.content.conversionRates)
        guard value.components.count == 1, value.movements.count == 1, let movement = value.movements.first,
            movement.accountUnit == source.movement.accountUnit, movement.amount == expected,
            own?.multiplier == accepted?.multiplier
        else { throw DomainValidationError.invalidValue("component movement amount") }
    }

    /// A restored return takes up what the other returns of its deposit changed while it was in Trash, so that their
    /// cash stays on the exact total. A deposit needs one correction. A return that would then move no cash keeps its
    /// cash, and the deposit limits decide.
    static func reconciled(
        _ restored: [LedgerEvent], among events: [LedgerEvent], units: [AccountUnit]
    ) throws -> [LedgerEvent] {
        var seen = Set<EntityID<LedgerEvent>>()
        var result: [LedgerEvent] = []
        for event in restored {
            guard let source = event.content.annotations.settles, !seen.contains(source.id),
                let part = event.components.first(where: { $0.purpose == .depositReturn }),
                let movement = event.movements.first, movement.amount.currency != part.amount.currency,
                let deposit = events.first(where: { $0.id == source.id && $0.metadata.state.hasFinancialEffect }),
                let unit = units.first(where: { $0.id == movement.accountUnit.id })
            else { continue }
            seen.insert(source.id)
            let cash = try next(part.amount, of: deposit, among: events, excluding: event.id)
            guard cash.isPositive, cash != movement.amount else { continue }
            let corrected = try AccountMovement(
                id: movement.id, metadata: movement.metadata, component: movement.component, unit: unit, amount: cash)
            result.append(
                try LedgerEvent(
                    id: event.id, metadata: event.metadata, dates: event.dates,
                    content: .init(
                        components: event.components, movements: [corrected],
                        classifications: event.content.classifications, tagLinks: event.content.tagLinks,
                        annotations: event.content.annotations)))
        }
        return result
    }

    fileprivate static func exposure(
        of deposit: LedgerEvent
    ) throws -> (component: EventComponent, movement: AccountMovement) {
        guard let component = deposit.components.first(where: { $0.purpose == .depositExposure }),
            let movement = deposit.movements.first(where: { $0.component.id == component.id })
        else { throw DomainValidationError.invalidState("deposit source") }
        return (component, movement)
    }
}

extension LedgerBook {
    /// The settlements of a deposit stay inside its amount and its cash. Trash can only lower both totals.
    func validateDepositSettlements() throws {
        let settlements = events.filter { event in
            event.metadata.state.hasFinancialEffect && event.content.annotations.settles != nil
                && event.components.contains { [.depositReturn, .retainedDeposit].contains($0.purpose) }
        }
        guard !settlements.isEmpty else { return }
        let bySource = Dictionary(grouping: settlements) { $0.content.annotations.settles?.id }
        let ordered = bySource.sorted { String(describing: $0.key?.rawValue) < String(describing: $1.key?.rawValue) }
        for (id, linked) in ordered {
            guard let deposit = events.first(where: { $0.id == id }) else {
                throw DomainValidationError.invalidState("deposit source")
            }
            let source = try DepositReturnCash.exposure(of: deposit)
            guard deposit.metadata.state.hasFinancialEffect else { continue }
            var left = source.component.amount
            var cash = try source.movement.amount.negated()
            for event in linked {
                for part in event.components where [.depositReturn, .retainedDeposit].contains(part.purpose) {
                    left = try left.subtracting(part.amount)
                    for movement in event.movements
                    where movement.component.id == part.id && movement.accountUnit == source.movement.accountUnit {
                        cash = try cash.subtracting(movement.amount)
                    }
                }
            }
            guard !left.isNegative, !cash.isNegative else {
                throw DomainValidationError.invalidValue("settlement amount")
            }
        }
    }
}
