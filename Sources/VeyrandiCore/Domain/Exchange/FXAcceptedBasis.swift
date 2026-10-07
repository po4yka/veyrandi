public struct FXAcceptedBasis: Hashable, Sendable {
    public let basis: ExchangeRateBasis
    public let derivation: FXConversion
    public let quantization: QuantizedDecimal
}

extension FXConversion {
    public func acceptedBasis(pair: CurrencyPair, quantization: DecimalQuantization) throws -> FXAcceptedBasis {
        guard pair.source.code == sourceCurrency, pair.destination.code == destinationCurrency,
            let leg = legs.first
        else { throw FXError.invalidRequest }
        let decimal = try multiplier.quantized(using: quantization)
        guard decimal.value.isPositive else { throw DomainValidationError.precisionLoss }
        let evidence = try RateProvenance(source: "\(leg.source.rawValue):\(leg.evidence.provider)", date: date)
        let basis = try ExchangeRateBasis(pair: pair, rate: decimal.value, provenance: evidence)
        return FXAcceptedBasis(basis: basis, derivation: self, quantization: decimal)
    }
    public func applying(to money: Money, destination: Currency) throws -> ExactQuantity {
        guard money.currency.code == sourceCurrency, destination.code == destinationCurrency else {
            throw FXError.invalidRequest
        }
        return ExactQuantity(
            value: try ExactRational(money.amount).multiplied(by: multiplier), unit: .money(destination))
    }
}
