public struct FXAcceptedBasis: Hashable, Sendable {
    public let basis: ExchangeRateBasis
    public let derivation: FXConversion
    public let quantization: QuantizedDecimal
}

extension FXConversion {
    /// The provenance source text of an accepted basis: the source, then the kind and provider of every leg,
    /// as `<source>:<kind>/<provider>` joined by `+` for each extra leg. It is empty without legs.
    public var provenanceSource: String {
        guard let first = legs.first else { return "" }
        let parts = legs.map { "\($0.evidence.kind.rawValue)/\($0.evidence.provider)" }
        return "\(first.source.rawValue):" + parts.joined(separator: "+")
    }

    public func acceptedBasis(
        pair: CurrencyPair, quantization: DecimalQuantization, id: EntityID<ExchangeRateBasis> = .init()
    ) throws -> FXAcceptedBasis {
        guard pair.source.code == sourceCurrency, pair.destination.code == destinationCurrency,
            let leg = legs.first
        else { throw FXError.invalidRequest }
        let decimal = try multiplier.quantized(using: quantization)
        guard decimal.value.isPositive else { throw DomainValidationError.precisionLoss }
        let evidence = try RateProvenance(
            source: provenanceSource, date: date, observedAt: leg.evidence.publication?.instant)
        let basis = try ExchangeRateBasis(id: id, pair: pair, rate: decimal.value, provenance: evidence)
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
