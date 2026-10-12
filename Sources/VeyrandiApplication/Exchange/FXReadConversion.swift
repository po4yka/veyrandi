public import VeyrandiCore

extension FXRead {
    public func conversion(pair: CurrencyPair, kind: FXRateKind, allowsStale: Bool = false) throws -> FXConversion {
        let result = try FXConversion.resolve(
            table: table, from: pair.source.code, to: pair.destination.code,
            asOf: cutoff, kind: kind)
        try validate(result, allowsStale: allowsStale)
        return result
    }
    public func bankConversion(pair: CurrencyPair, allowsStale: Bool = false) throws -> FXConversion {
        let result = try FXConversion.bankResolve(
            table: table, from: pair.source.code, to: pair.destination.code,
            asOf: cutoff)
        try validate(result, allowsStale: allowsStale)
        return result
    }
    private func validate(_ result: FXConversion, allowsStale: Bool) throws {
        if !allowsStale, result.freshnessDate.days(to: cutoff) > maximumAgeDays { throw FXError.stale }
    }
}
