# Design

## Context

See proposal.md for motivation. The issue file `fx-integrations.json` holds 39 issues: 34 confirmed and 5 uncertain (F686, F203, F200, F201, F187). Confirmed issues start from a failing public-boundary test. Uncertain issues start from a test that tries to reproduce the claim. The code changes only if the test shows a defect; otherwise the test pins the documented behavior and the issue closes as "not reproduced offline". The code is an adapter layer with no stored state. `FXProviderClient` and the transports are immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim, and every call site changes in the same commit.

Live check on 2026-10-07 (public GET requests, no credential, no private data): the Federal Reserve Data Download Program accepts both `from=2026-09-28` and `from=09/28/2026`, and a window that holds only a weekend returns the header rows and no data rows. The live header cell is `Unique Identifier: ` with a trailing space, but `FXCSV.federalReserve` compares to `Unique Identifier:` without it. The parser must trim the first cell. This is recorded under F187 and tested with a fixture that has the trailing space.

## Goals / Non-Goals

- Goal: dated, range and latest reads that return the correct observation or fail with a typed error; credential and transport behavior that is tested against the real URLSession and Keychain code paths; one source of truth for limits and ordering.
- Non-goal: change `FXRateService`, the cache or the cache key (Application area). Hand-off: after an empty eligible table the service still overwrites a cached table, and `FXQuery.currencies` still fragments the cache key.
- Non-goal: add providers, retries or automatic source changes.

## Public test boundaries

- `FXProviderClient.fetch(_:)` with fixture and recording transports (`FXFixtureTransport`, `FXRequestRecorder`): requests, ranges, dates, errors, normalization, order, Treasury. Files `FXRangeTests`, `FXTreasuryTests`, `FXRequestShapeTests`, `FXProviderErrorTests`, `FXGoldenTests`, and the existing contract files.
- `FXURLSessionTransport` through a `URLProtocol` stub. The test target uses `@testable import VeyrandiIntegrations` for the internal initializer that takes a `URLSessionConfiguration`.
- `FXKeychainCredentials` through its public API on a unique service name per test, plus an internal status-mapping function and query builder. The round-trip tests use the internal option `dataProtection: false`, because an unsigned macOS test host has no keychain entitlement and the data protection keychain returns `errSecMissingEntitlement` there. A separate test asserts that the production query sets `kSecUseDataProtectionKeychain` to true.
- `FXCSV.parse`, `FXJSONParser` and `FXNumeric` through `@testable import` for parser corner cases that no source emits in fixtures.

## Decisions

### Request spans (F165, F188, F196, F183)

`requestedDates` returns `[FinancialDate?]` and expands every range to one entry per day. Replace it with an internal `FXRequestSpan` (`latest`, `day(d)`, `span(start, end)`) and let `FXRequests` build the URL from the span. Per source: ECB range stays one request for the history file. Federal Reserve `day(d)` requests `from = d - 10 days`, `to = d`, and `span` requests `from`/`to` of the range; `filtered` already keeps the latest observation at or before a date, and a window with no rows gives an empty table, which happens only when all 10 days hold no observation. Treasury `span` requests `record_date:gte:start,record_date:lte:end`, sorted by `-record_date,country_currency_desc`, and pages through the result; no per-day discovery. Other daily sources keep one request per day. The budget pre-check counts the real minimum cost: 1 for a span, 2 for a Treasury day or latest read (discovery plus first page), and the number of days for per-day sources. Treasury discovery uses `page[size]=1`. Cost accepted: Treasury latest and date reads still spend two requests, because the snapshot date must be known before the `eq` page query. The verifier's suggestion to reuse the discovery response as page 1 is not taken: the discovery page holds one row, and the `eq` pages hold the whole snapshot.

Future days (F196): the cap is the UTC day of `dependencies.now()`. Only NBG and CBR publish the next day's table early, so only they get the cap plus one day. Other providers can reject a date that has not started, and the all-or-nothing rule would then fail the whole range. Days after the cap are not requested. The all-or-nothing rule stays, because the spec says a failed read never publishes a partial successful table. Conservative choice: no tolerance for failed days.

### Next-day publication (F199)

The root cause is split. `FXRateService` filters a future-only table to empty and overwrites the cache; that belongs to the Application area. In Integrations, after a latest read of NBG or CBR, if the smallest observation date is after the UTC day of the retrieval clock, the client sends one dated request for the day before that date and merges the two tables. The merged table holds both dates. Conversion at today's cutoff uses the earlier date, and the service never sees a table without an eligible row. Alternative rejected: always send a dated request, which doubles traffic on every latest read. The extra request counts against the budget.

### Unmapped evidence period (F175)

`filtered` takes the dates of observations and unmapped entries together and applies one predicate: latest keeps the maximum date (Treasury only), date keeps the maximum date at or before the day, range keeps dates inside the range. Observations and unmapped entries use the same selected date set.

### Single place for limits (F179, F177)

Add an internal `FXResponseLimit.bytes(for: FXSource)` (4,000,000; ECB 32,000,000). `FXLiveProviders`, `check()`, `FXJSONParser`, `FXXMLRates` and `FXCSV` take the value from it. `check()` keeps comparing with the source limit, not with the transport setting, because the transport is replaceable in tests and the limit is a source property. CSV parsing runs over `data.utf8`, with integer counters for the field length (bytes) and the row count. The field limit stays 100,000 and counts bytes. Delimiters are ASCII, so a byte scan is correct for UTF-8, and each field is decoded once when it closes.

### HTTP status and typed errors (F204, F172, F169)

`check()` maps 401/403 to `unauthorized` only if `FXCapabilities.requiresCredential`; otherwise `http(status)`. `providerError` gains `inactive-account` (unauthorized), `plan-upgrade-required` (unsupported) and `no-data-available` (unavailable). Add `FXError.credentialStoreUnavailable` to `VeyrandiCore`. The Keychain store throws it for every status other than success and not-found, and for a payload that is not UTF-8. `FXRequests.credential()` throws it when a foreign error escapes the injected store, instead of `unauthorized`. The existing test `foreignCredentialErrorIsSanitized` changes its expectation. One new case is enough: callers need to tell a store problem from a rejected key, and a corrupt item is a store problem. This is the only edit outside the owned directories, and no code switches exhaustively over `FXError`.

### Request redaction and encoding (F205, F180, F181, F186, F173)

`FXHTTPRequest` adds `CustomDebugStringConvertible` and `CustomReflectable` (empty children), both with the host-only text. Query items are built as `percentEncodedQueryItems` with one helper that escapes everything outside `A-Z a-z 0-9 - . _ ~`, so a key with `+` or `&` is safe. Tests read the items back through `queryItems`, which decodes them. `Accept` is `application/json`, `application/xml` (CBR, ECB) or `text/csv` (Federal Reserve). `dateParameter` becomes optional per source: `nbg`, `cbr` (`date_req`), `frankfurter`, `currencyAPI`, `exchangeRateHost`, and `tbc` for `.tbcOfficial`; nothing for ECB, Federal Reserve, Treasury, ExchangeRate-API and Open Exchange Rates (date is in the path). `FXQuery.currencies` stays a coverage hint: forwarding it would change which pivot legs exist and would need per-provider parameters that the reviewed contracts do not all define. The docs say so, and a request-shape test pins that no currency filter is sent. The cache-key part of F173 is handed to the Application area.

### Transport (F790, F206, F178)

Replace `session.bytes` with a classic data task that reports to one per-task delegate (`task.delegate`). A probe showed that `data(for:delegate:)` does not call the data delegate methods, so the continuation form is used. The delegate refuses redirects, rejects a declared length over the limit in `didReceive response`, appends each chunk in `didReceive data`, and cancels the task with a recorded `responseTooLarge` when the total passes the limit; `withTaskCancellationHandler` cancels the task when the caller is cancelled. The session keeps one small delegate that only reports `didBecomeInvalidWithError` to an internal callback, which is how the test observes the invalidation without sleeping. `deinit` calls `finishTasksAndInvalidate()`. `FXLiveProviders.all()` creates one transport per distinct limit instead of 12.

### Provider text and dates (F192, F209, F168, F185, F202, F166)

`FXNumeric.decimal` gets a `decimalComma: Bool` parameter that only `quote()` sets, and only for `source == .cbr`; the comma form is `^[0-9]+,[0-9]+$`. The exponent form is parsed with the anchored grammar `^-?[0-9]+(\.[0-9]+)?[eE][+-]?[0-9]+$`; the exponent range stays -128...128. `stamp()` accepts only `^[0-9]+(\.[0-9]+)?$` and the range 631152000 (1990-01-01) through 253402300799. `FXDateText.parse` validates the part after `T` with `^T[0-9]{2}:[0-9]{2}(:[0-9]{2}(\.[0-9]+)?)?(Z|[+-][0-9]{2}:?[0-9]{2})?$`. `quote(base:code:value:nominal:)` takes autoclosures and checks registry membership before it reads the value text. `time_next_update_unix` and the NBG item `date` map `.null` to nil. `standard`, `currencyAPI` and `exchangeHost` pass `dateRole: .observation`. The `.effective` default of `FXPublication` is in Core and stays; the three call sites choose explicitly. Dated reads of these sources compare the response date with `requestedDate` and fail with `invalidResponse` when it is later (earlier is allowed: the source returns its own prior publication). The ExchangeRate-API paid history path (`requestedDate != nil`) uses a new `history` decoder: date from `year`/`month`/`day`, must equal the requested date, publication has no instant and date role observation. Fail-closed for in-registry invalid values stays and is documented.

### Treasury mapping and snapshot checks (F171, F207, F190)

The default mapping becomes a table of `(identifier, code, since)`; "Turkey-Lira" has `since 2015-01-01` and every other entry has no bound. The `treasury(...)` loop looks up the mapping for the row date first. For a mapped row an unparseable or non-positive rate still throws `invalidResponse`. For an unmapped row it records the identifier and date and sets `value` to nil when the rate is not a positive decimal. "Turkey-New Lira" is not added: no reviewed document requires it, and an unmapped row is the safe state. Pagination sorts by `-record_date,country_currency_desc` and the snapshot code sums raw rows across pages and compares with `meta.total-count`. Conservative choice: a missing `total-count` is an invalid response, so a page without the count cannot hide a skipped row. Existing fixtures gain the count.

### Deterministic order (F737)

`table()` sorts with a key tuple of date, base, quote, kind, provider, canonical value, canonical nominal, publication instant, raw date, date role and series identifier. Unmapped entries sort by identifier, date and canonical value. The test asserts the explicit expected order for two input orders. Hash seeding is per process, so the red run may need repeated invocations; record the run that fails.

### Keychain (F182, F169)

`identity()` adds `kSecUseDataProtectionKeychain: true` (it is ignored on iOS). Status mapping is one internal function, tested with `errSecInteractionNotAllowed`, `errSecAuthFailed`, `errSecItemNotFound` and success.

### Uncertain issues (F686, F203, F200, F201, F187)

- F686 NBG date: no sample shows a non-midnight UTC value. The test feeds `2026-10-02T20:00:00.000Z` as `validFromDate` and pins the current rule (the written calendar day; the raw text is kept in the publication). No code change unless the NBG documentation in `docs/currency-rate-source-research.md` shows otherwise. The docs gain one sentence on this rule.
- F203 Frankfurter blend: the docs define the blend date as the source date with contributors kept. The test pins that the referenceDate is the aggregate date and every contributor date is retained. No change; the hand-off to the Application area is that staleness could use the oldest non-excluded contributor.
- F200 TBC dated reads: the endpoint contract supports a `date` parameter and the docs already disclose that the effective date is unconfirmed. Conservative choice: keep the feature, keep the disclosure, and test that dated rows carry date role observation and a raw-date text that says the date is the requested day. No change.
- F201 TBC nominal: the unit assumption is disclosed in the docs. A test pins value-per-unit for RUB (rate 0.03 per unit stays 0.03). The docs gain "verify against live data before relying on currencies NBG quotes per 100". Failing closed for unverified currencies would reject data that may be correct and needs a currency list that no reviewed source gives.
- F187 Federal Reserve format: verified live (see Context). ISO dates stay. The helper that builds the window and the request-shape test are part of F188. The trailing-space header defect is fixed here.

### Fixtures (F785, F184)

The Federal Reserve fixture is replaced by a sample shaped like the live file: quoted cells, `Unique Identifier: ` with the trailing space, one `RXI$US` series (USD per EUR) and one `RXI` series (foreign per USD). The test `allSourceReads` stays, and `FXGoldenTests` asserts base, quote, value, nominal, referenceDate, kind and provider for every fixture row.

## Risks

- The probe showed that `data(for:delegate:)` does not call the data delegate methods, so the transport uses a data task with a continuation (see Transport). A task can be cancelled before `start` stores the continuation; a lock-protected state machine in the collector keeps the first outcome and delivers it at `start`.
- Windowed Treasury and Federal Reserve queries are verified offline only through fixtures. The Federal Reserve format was checked live; the Treasury `gte`/`lte` filter is the documented Fiscal Data syntax and the same syntax as the existing `lte` and `eq` filters.
