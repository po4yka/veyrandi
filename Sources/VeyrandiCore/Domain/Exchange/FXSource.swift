public enum FXSource: String, CaseIterable, Codable, Sendable {
    case nbg, cbr, ecb, frankfurter, exchangeRateOpen, exchangeRatePaid
    case openExchangeRates, currencyAPI, exchangeRateHost, federalReserve, treasury, tbc
}

public enum FXRateKind: String, Codable, Sendable {
    case officialReference, blendedReference, indicativeMidpoint, reporting, bankBuy, bankSell, unspecified
}

public enum FXError: Error, Equatable, Sendable {
    case invalidRequest, invalidResponse, unsupported, missingCredential, unauthorized
    case quotaExceeded, transport, http(Int), responseTooLarge, resourceLimit
    case unavailable, stale, conflict, sourceDisabled, credentialStoreUnavailable
}
