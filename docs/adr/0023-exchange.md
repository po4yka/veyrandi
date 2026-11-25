# 0023. Decisions in Exchange

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Conversion rates

- `OperationConversion` rates are destination units per source unit. (`Sources/VeyrandiApplication/Exchange/OperationConversion.swift`)

### VeyrandiApplication: Currency conversion

- A conversion is an estimate (F-008). It adds no record and changes no balance. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- A rate older than freshDays is shown as old but still used. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- convert uses the newest rate of the pair, its inverse, or a cross through one currency. Nil means no rate exists, and the caller shows "unavailable", never a rate of one. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- A rate dated after today is not known yet on this day. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- A rate of the pair in either direction beats a cross rate. The newer of the two directions wins. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- A cross rate goes through the currency whose older leg is the newest. A tie goes to the first code. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- leg picks the newer of the two directions of a pair. On the same day the direct rate wins. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)
- On the same day the later observation wins, then the identity, so the input order never decides. (`Sources/VeyrandiApplication/Exchange/NativeCurrencyConverter.swift`)

### VeyrandiApplication: Exchange rates

- FXCacheKey identifies one provider response. Providers never read the currency set, so it is not part of the key. (`Sources/VeyrandiApplication/Exchange/FXQuery.swift`)
- An adapter must throw FXError. Any other error is a broken reply and not a retryable transport fault. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- A failing cache must not replace the provider error that the caller needs to see. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- The cache holds public data. A failed save must not discard rates that were just fetched. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- The bank day of a dated source can start before the caller's day. inForce adds the table in force on asOf, so a caller in any time zone gets a rate, and later rows stay out. A failed extra read keeps the latest table. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- The latest table is good evidence. A failed extra read must not discard it. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- bounded rejects a period that starts after asOf and clamps a range end to it, so no request asks for the future. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- sharedFetch lets each waiter hold its own continuation. A cancelled caller returns at once, and the provider task is cancelled only when every waiter has left. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- The cancel handler can run before the registration, so the code checks cancellation here as well. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- A flight that every waiter left was removed already. Its late result is dropped. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)
- A source that stamps the UTC day can be one day ahead of a caller west of UTC. The cutoff follows the retrieval day but never exceeds asOf plus one day, so an old cached table cannot widen it. (`Sources/VeyrandiApplication/Exchange/FXRateService.swift`)

### VeyrandiCore: FX rates

- A bank buy or sell rate is one-sided. Inverting it is wrong, so only bankResolve may use these kinds. (`Sources/VeyrandiCore/Domain/Exchange/FXConversion.swift`)
- Candidate paths come in row order with one leg count. The first path is the smallest by row key. (`Sources/VeyrandiCore/Domain/Exchange/FXConversion.swift`)
- The resolver uses paths through a common pivot only when the pair has no direct or inverse observation. (`Sources/VeyrandiCore/Domain/Exchange/FXConversion.swift`)
- A blended rate is no fresher than its stalest input. Its freshness date is the oldest non-excluded contributor date, capped at the reference date. (`Sources/VeyrandiCore/Domain/Exchange/FXObservation.swift`)
- Observations have a total order. Rows that compare equal differ only in contributor detail and carry the same rate, so either row is valid. (`Sources/VeyrandiCore/Domain/Exchange/FXObservation.swift`)
- The code keeps the first quote per identity. It compares exact rationals only when a later quote differs as published. (`Sources/VeyrandiCore/Domain/Exchange/FXObservation.swift`)

### VeyrandiIntegrations: Exchange rates

- requestSpans never reaches past the retrieval day in UTC, except for NBG and CBR, which publish the next day table early and get one more day. A provider can reject a date that has not started. (`Sources/VeyrandiIntegrations/Exchange/FXFetch.swift`)
- NBG and CBR publish the next day table early, so a latest read can hold only dates after the retrieval day. The follow-up asks for the table in force on the retrieval day. (`Sources/VeyrandiIntegrations/Exchange/FXFetch.swift`)
- The ExchangeRate-API historical response has no timestamp. The day is in year, month and day, and it must be the requested day. (`Sources/VeyrandiIntegrations/Exchange/FXJSONRates.swift`)
- A stored credential item that is missing or not UTF-8 is a damaged store, not a rejected key. (`Sources/VeyrandiIntegrations/Exchange/FXKeychainCredentials.swift`)
- quote checks the registry before it reads the value, so a bad value for a dropped code never fails the table. A bad value for a registered code still fails it. (`Sources/VeyrandiIntegrations/Exchange/FXNormalization.swift`)
- A dated read may get an earlier publication, because the provider returns its latest one before the day. A publication after the day is a wrong answer and is never filtered into an empty table. (`Sources/VeyrandiIntegrations/Exchange/FXNormalization.swift`)
- earliestInstant is 1990-01-01T00:00:00Z. An earlier provider instant is a missing value, not a rate from 1970. (`Sources/VeyrandiIntegrations/Exchange/FXNormalization.swift`)
- The decimal comma (80,5) is read only when the source writes it, which is the Bank of Russia. (`Sources/VeyrandiIntegrations/Exchange/FXParsing.swift`)
- Query items are percent-encoded outside the unreserved set, so a credential with +, & or % stays one value. (`Sources/VeyrandiIntegrations/Exchange/FXRequests.swift`)
- A Treasury row that is only kept as evidence must not fail the read, so the rate is checked after the mapping. (`Sources/VeyrandiIntegrations/Exchange/FXTreasury.swift`)
- Fiscal Data reused Turkey-Lira for the old lira until 2007 and the new lira from 2015, so only the later period maps to TRY. The caller mappings win on every date. (`Sources/VeyrandiIntegrations/Exchange/FXTreasury.swift`)
- The rows of all Treasury pages must add up to meta.total-count. A page that skipped or repeated a row fails the read instead of publishing a partial table. (`Sources/VeyrandiIntegrations/Exchange/FXTreasuryFetch.swift`)

### VeyrandiIntegrations: Keychain

- kSecUseDataProtectionKeychain makes macOS use the same Keychain as iOS. The legacy macOS Keychain ignores kSecAttrAccessible. A test store names its file Keychain for an add (kSecUseKeychain) and a search (kSecMatchSearchList). (`Sources/VeyrandiIntegrations/Exchange/FXKeychainCredentials.swift`)

### VeyrandiIntegrations: Keychain tests

- An unsigned macOS test host has no data protection Keychain entitlement, and the login Keychain belongs to the host user. Tests pass a temporary file Keychain. (`Sources/VeyrandiIntegrations/Exchange/FXKeychainCredentials.swift`)

### VeyrandiIntegrations: Rate feeds

- Central-bank feeds are an owner decision of 2026-11-09. One keyless request goes to the chosen bank over the ephemeral HTTPS transport. The request names no account, record or amount. (`Sources/VeyrandiIntegrations/Exchange/NativeCentralBankRates.swift`)
- A row whose nominal has a prime factor other than 2 and 5 has no exact decimal rate and is left out. A latest table dated after the local day is followed by a read of that day. No rows is a failure. (`Sources/VeyrandiIntegrations/Exchange/NativeCentralBankRates.swift`)
- perUnit divides value by nominal. The quotient is an exact decimal only when the nominal has no prime factor other than 2 and 5. A nominal such as 3 or 7 has no exact decimal rate. (`Sources/VeyrandiIntegrations/Exchange/NativeCentralBankRates.swift`)
