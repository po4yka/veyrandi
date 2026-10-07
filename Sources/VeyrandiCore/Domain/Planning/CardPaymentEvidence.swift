enum CardPaymentEvidence {
    static func validate(
        actual: ResolvedFinancialComponent, binding: CardReserveBinding, read: CardFundingRead
    ) throws {
        guard actual.component.purpose == .debtPrincipal else {
            throw DomainValidationError.invalidValue("card payment principal")
        }
        let outgoing = actual.movements.filter { $0.amount.isNegative }
        guard !outgoing.isEmpty,
            outgoing.allSatisfy({ movement in
                guard let unit = read.funding.records.units.first(where: { $0.id == movement.accountUnit.id }) else {
                    return false
                }
                return read.funding.records.accounts.contains {
                    $0.id == unit.account.id && $0.inclusion.liquidFunding && $0.type != .credit
                }
            })
        else { throw DomainValidationError.invalidValue("card payment liquid source") }
        let incoming = try creditedMovements(actual: actual, binding: binding)
        guard let first = incoming.first, Set(incoming.map(\.component)).count == 1 else {
            throw DomainValidationError.invalidValue("card payment credit part")
        }
        let total = try PlanningValidation.total(incoming.map(\.amount), currency: first.amount.currency)
        if total.currency == actual.component.amount.currency {
            guard total == actual.component.amount else {
                throw DomainValidationError.invalidValue("card payment amount")
            }
            return
        }
        guard
            let selected = try ExchangeSelection.select(
                pair: .init(
                    source: actual.component.amount.currency,
                    destination: total.currency), asOf: actual.event.dates.financialDate,
                rates: actual.event.content.conversionRates
            )
        else {
            throw DomainValidationError.missingReference("accepted card conversion")
        }
        let source = selected.inverted ? total : actual.component.amount
        let expected = selected.inverted ? actual.component.amount : total
        let converted = try MoneyCalculations.convert(source, using: selected.observation)
        let quantized = try MoneyCalculations.quantize(
            converted,
            using: DecimalQuantization(scale: expected.currency.minorUnits, rounding: .halfEven)
        ).money
        guard quantized == expected else { throw DomainValidationError.invalidValue("card payment conversion") }
    }

    /// A same-currency payment is one component that moves cash out and card debt down. A foreign payment has a paid
    /// part and a separate received part with no record tying them, so it is unambiguous only when the event has a
    /// single paid principal part.
    private static func creditedMovements(
        actual: ResolvedFinancialComponent, binding: CardReserveBinding
    ) throws -> [AccountMovement] {
        let own = actual.movements.filter { $0.accountUnit == binding.card && $0.amount.isPositive }
        if !own.isEmpty { return own }
        let principals = Set(actual.event.components.filter { $0.purpose == .debtPrincipal }.map(\.id))
        let paidParts = Set(
            actual.event.movements.filter { $0.amount.isNegative && principals.contains($0.component.id) }
                .map(\.component))
        guard paidParts.count == 1 else { throw DomainValidationError.invalidValue("card payment credit part") }
        return actual.event.movements.filter {
            $0.accountUnit == binding.card && $0.amount.isPositive && principals.contains($0.component.id)
        }
    }

    static func reserveConversion(
        _ request: CardFundingRequest, actual: ResolvedFinancialComponent, read: CardFundingRead
    ) throws -> ExchangeRateBasis? {
        guard case .repayment = request.adjustment.action,
            request.adjustment.amount.currency != actual.component.amount.currency
        else { return nil }
        let rates = request.adjustment.conversion.map { [$0] } ?? actual.event.content.conversionRates
        let date = request.adjustment.conversion == nil ? actual.event.dates.financialDate : read.funding.cutoff
        guard
            let selected = try ExchangeSelection.select(
                pair: .init(source: request.adjustment.amount.currency, destination: actual.component.amount.currency),
                asOf: date, rates: rates)
        else {
            throw DomainValidationError.missingReference("accepted reserve conversion")
        }
        return selected.observation
    }

    static func converted(
        _ amount: Money, to currency: Currency, event: LedgerEvent, cutoff: FinancialDate,
        explicit: ExchangeRateBasis? = nil
    ) throws -> ExactQuantity {
        if amount.currency == currency { return MoneyCalculations.quantity(amount) }
        let rates = explicit.map { [$0] } ?? event.content.conversionRates
        let date = explicit == nil ? event.dates.financialDate : cutoff
        guard
            let rate = try ExchangeSelection.select(
                pair: .init(source: amount.currency, destination: currency),
                asOf: date, rates: rates)
        else { throw DomainValidationError.missingReference("accepted card conversion") }
        return try .init(value: ExactRational(amount.amount).multiplied(by: rate.multiplier), unit: .money(currency))
    }
}
