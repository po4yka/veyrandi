# Currency rate integrations

Status: implemented shared API, 2026-10-04. The app needs no application server.
Requests go from the device straight to each selected provider. See
[source research](currency-rate-source-research.md) for data rights, coverage,
update schedules and official references.

## Central-bank feeds in Settings (2026-11-09)

Owner decision 2026-11-09 ([product decisions](product-decisions.md)): the
person can turn on one official feed in Settings > Currency and rates > Rate
feed: the National Bank of Georgia (GEL), the European Central Bank (EUR) or
the Bank of Russia (RUB). `NativeCentralBankRates` reads the latest table of
that bank only, with no key, through `FXLiveProviders` and the ephemeral HTTPS
transport. A confirmation states what the bank sees before the feed turns on.
The app reads the feed at most once a day at launch, or on Update now; nothing
is sent while no feed is on. Each row becomes a rate of one unit against the bank
currency with the bank as its provenance; a row whose nominal is not a power of
ten is left out. The local currency preferences keep the rates of the feed that
is on; turning it off, or choosing another bank, drops them. A manual rate of
the same currencies and day wins over a feed rate. The ECB rates show the
attribution "Source: European Central Bank" with a link. Isolated UI-test
stores use fixed rates and never reach a bank.

**Open release item:** each of the three feeds needs a rights check for use in a
paid app before release (see [rights and release limits](currency-rate-source-research.md#rights-and-release-limits)).
The owner decision does not settle it, and this work does not decide it.

## Public modules

- `VeyrandiCore` owns immutable quotes, nominal quantities, provenance, dates,
  exact conversions and accepted calculation bases.
- `VeyrandiApplication` owns queries, source capabilities, the rate service,
  explicit source enablement and cache interfaces.
- `VeyrandiIntegrations` owns API requests, JSON/XML/CSV normalization,
  URLSession transport and the device Keychain credential store.

`FXCapabilities.registry` lists all twelve routes. No route is enabled by default.
The composition root supplies `enabledSources` after the user selects a source
and the product confirms the applicable terms. `rightsRequireReview` is true for
all routes. This flag is disclosure metadata, not a legal approval mechanism.
Do not put a shared publisher secret into an app binary. Paid requests use a
user-supplied credential; app-funded access still needs an approved provider
contract that permits secure direct native access.

## Source routes

| `FXSource` | Format | Credential | Periods and variants |
| --- | --- | --- | --- |
| `nbg` | JSON | None | Latest, date, range; GEL reference pivot; quantity retained |
| `cbr` | XML | None | Latest, date, range; RUB reference pivot; nominal retained |
| `ecb` | XML | None | Latest or bulk historical date/range; EUR reference pivot |
| `frankfurter` | JSON v2 | None | Latest, date, range; blend or `.provider("ECB")`; contributor dates retained |
| `exchangeRateOpen` | JSON | None | Latest only; USD indicative pivot |
| `exchangeRatePaid` | JSON | User key in provider path | Latest, date, range; history needs a suitable plan |
| `openExchangeRates` | JSON | Token header | Latest, date, range; USD pivot; plan limits apply |
| `currencyAPI` | JSON | `apikey` header | Latest, date, range; rate type remains unspecified |
| `exchangeRateHost` | JSON | `access_key` query | Latest, date, range; plan limits apply |
| `federalReserve` | CSV H.10 | None | Latest observations, date, range; per-series quote direction |
| `treasury` | JSON Fiscal Data | None | Latest quarter, quarter at/before date, range; reporting rates |
| `tbc` | JSON | `apikey` header | Latest bank buy/sell; `.tbcOfficial` adds date/range; optional sandbox host |

Historical ranges have at most 366 days. A range never reaches past the
retrieval day in UTC, except NBG and CBR, which publish the next day's table
early and get one more day. Providers can reject a date that has not started,
so later days are not requested, and a range that starts after the last allowed
day returns an empty table without a request. Daily endpoints
are called once per requested date. ECB, Federal Reserve and Treasury ranges are
one windowed request each (Treasury adds one request per extra page).
`FXProviderOptions.maximumRequests` defaults to 32 and can be set from 1
through 366. A read fails before any request when its minimum cost exceeds the
budget: one request per span or day, and two for a Treasury latest or date read
(discovery plus the first page). Treasury pagination uses the same budget. A
failed day fails the whole read; a partial table is never returned. Split long
periods into explicit queries and choose a budget that respects provider
quotas. There are no silent retries or automatic source changes.

Requests send `Accept: application/xml` to CBR and ECB, `text/csv` to the Federal Reserve and `application/json` to every other source. Only sources that define a date parameter receive one: NBG, Frankfurter, currencyAPI, exchangerate.host and the TBC official route send `date`, and CBR sends `date_req`. ExchangeRate-API and Open Exchange Rates put the day in the path, and ECB, the Federal Reserve and Treasury express it as a file, `from`/`to` window or `filter`. Query values are percent-encoded outside the unreserved characters, so an exchangerate.host key with `+` or `&` stays one value. `FXQuery.currencies` is a coverage hint for the result: no request carries it, because forwarding it would change which pivot legs exist and the reviewed contracts do not all define a filter.

NBG and CBR publish the next day's table early. When a latest read holds only
dates after the retrieval day in UTC, the client sends one more dated request
for the day before the earliest date and merges both tables, so a conversion at
today's cutoff finds the table in force. The extra request counts against the
budget.

A Federal Reserve date read requests the ten days that end on the date and keeps
the latest observation at or before it, so weekends and holidays resolve to the
previous business day. A Federal Reserve range reads exactly the range.

Treasury latest and date reads first discover the relevant quarter with a one-row
request (`page[size]=1`), then read every page of 1,000 rows for that exact quarter.
Pages sort by `-record_date,country_currency_desc`, so a row cannot move between pages. The rows of all pages must add up to `meta.total-count`; a missing count or a different row total fails the read with an invalid response, because a skipped row would otherwise leave a partial table. A Treasury range reads every page of one
window query on `record_date`. Its human currency names need explicit ISO mappings. The adapter
has mappings for the four priority currencies and selected major currencies.
Additional mappings can be supplied through `treasuryMappings`. Unmapped names,
exact values and record dates remain in `FXTable.unmapped`; they are not guessed.
An unmapped row is evidence only: a zero, malformed or missing rate does not fail the read and is kept with a nil value, while a mapped row with an unusable rate still fails it. Fiscal Data used the label "Turkey-Lira" for the old lira until 2007 (values near 1,420,000 per dollar on 2003-12-31) and for the new lira from 2015, so the default mapping to TRY applies only to record dates from 2015-01-01; earlier rows stay unmapped. A mapping from `treasuryMappings` applies to every date.

## UI integration example

```swift
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

let credentials = try FXKeychainCredentials()
let provider = try FXLiveProviders.make(
    source: .nbg, credentials: credentials, options: FXProviderOptions()
)
let service = try FXRateService(
    providers: [provider],
    cache: FXMemoryCache(),
    enabledSources: [.nbg]
)
let today = try FinancialDate(year: 2026, month: 10, day: 4)
let query = try FXQuery(source: .nbg, currencies: ["USD", "EUR", "RUB", "GEL"])
let read = try await service.read(query, asOf: today, policy: FXReadPolicy())
let pair = try CurrencyPair(
    source: Currency(code: "USD", minorUnits: 2),
    destination: Currency(code: "GEL", minorUnits: 2)
)
let conversion = try read.conversion(pair: pair, kind: .officialReference)
```

Construct services outside views and inject the application service into view
state. The caller supplies its financial date, normally derived from the device
calendar. The adapter uses UTC only to interpret provider timestamps. It does
not infer the user's financial date or bank event date.

Some adapters stamp rows with the UTC day of a provider instant or of the retrieval
time: `exchangeRateOpen`, `exchangeRatePaid`, `openExchangeRates`, `currencyAPI`,
`exchangeRateHost` and the standard `tbc` variant (`FXCapabilities.stampsUTCDay`).
For a caller west of UTC that day can be one day ahead of the caller's financial
date. A latest read of these sources therefore uses the cutoff `min(max(asOf, UTC
day of retrievedAt), asOf + 1 day)`. Dated sources and `tbcOfficial` keep `asOf`,
so a next-day table from them is still excluded. Date and range reads keep `asOf`.

`FXMemoryCache` keeps one table for each source, period and variant. The currency
set is not part of the key. When the cache is full, it removes the least recently
used entry. It never replaces a table with an older one, and an empty table never
replaces a table that has rows.

`FXRateService.read` rejects a date, or a range start, that is after the caller's
financial date with `invalidRequest`. It cuts a range that ends after that date
back to it before any request. The cut query is the provider argument and the
cache key. Concurrent reads of the same source, period and variant share one
provider request.

`FXRead` exposes network/cache origin, attribution URL, missing currencies,
stale currencies, availability and a safe refresh error. Availability describes
currency coverage: `complete` when every requested currency has a row, `partial`
when some do, and `unavailable` when none do. It does not promise that every pair
has a coherent path. `FXRead.table` holds only the rows up to the cutoff, with the
source, retrieval time, next update time and unmapped evidence of the fetched table.
`FXRead.conversion` and `FXRead.bankConversion` resolve at the cutoff, which for a
range read is the range end. For per-day pricing inside a range, call
`FXConversion.resolve` or `bankResolve` with `read.table` and an explicit `asOf`.
Conversion can still report `unavailable` or `conflict`. The default age limit
is four days; choose a different limit explicitly for quarterly reporting or
other source schedules. Stale conversions fail unless `allowsStale` is true.
`stale` and `staleCurrencies` judge each currency by its newest row. A conversion
needs both legs on one date, so it can fail as `stale` or `unavailable` while no
currency is stale; the conversion result is the pair check.

The supplied cache is bounded memory storage. It lasts only for the service
process. A future durable adapter can implement `FXRateCache`; persistence,
iCloud and sync are not part of this implementation. A failed refresh can use
cached evidence if allowed, but keeps its original dates and records the failure.
Cancellation propagates and does not return cached success, also when the cancel
arrives while the cache loads. An adapter must throw `FXError`; the service maps
any other error to `invalidResponse`. A cache that fails to load never replaces
the provider error: the caller sees the original typed error.
A credential store failure stays `credentialStoreUnavailable` in a thrown error
and in `FXRead.refreshError`; it is never reported as `unauthorized` or
`transport`.

The normalizers accept the Core fiat registry, including historical fiat codes.
They exclude metals, fund units and codes outside that registry from monetary
quotes. Treasury human labels use the separate unmapped evidence path above.
The registry check runs before the value is read: a null, object, zero or
malformed value for an excluded code is ignored. A malformed, zero or negative
value for a registered code fails the whole read with an invalid response, so a
table never hides a bad row (fail closed).

## Dates and exact calculations

A quote means `value` units of the quote currency for `nominal` units of the base
currency. Both are exact decimal tokens. Normalization never passes a rate
through a binary floating-point value. Division, inversion and pivot conversion
use `ExactRational`. JSON decimal exponents and the Bank of Russia decimal comma (one comma between digits, CBR only) are supported. Other decimal text, a timestamp that is not plain digits and a date text with a malformed time part fail the read. A provider instant before 1990-01-01 fails the read. Observations and unmapped entries are sorted by every field they hold, so the table does not depend on input or hash order.

`FXEvidence.referenceDate` is the source's date. `FXPublication.dateRole` explains
whether that date means an effective date, an observation day or a reporting
period. Optional publication instants and raw dates remain separate. NBG raw
JSON timestamps are not treated as confirmed publication times. TBC responses
have no timestamp in the reviewed SDK schema: their date is the requested day for dated official reads, or the retrieval day
for latest reads, and is explicitly marked as an observation. The official
[endpoint contract](https://developers.tbcbank.ge/reference/exchangerates-get-official-rates-api)
supports a date parameter; it does not confirm the returned effective date. The TBC official route interprets
`value` as GEL per currency unit; use NBG directly when nominal quantity and
an authoritative effective date are required.
A dated TBC official row carries the requested day, not a confirmed effective date, and its raw-date text says so; compare it with the NBG route when the effective date matters. The `value` field is taken as GEL per one unit with nominal 1. Verify per-unit quoting against live data before relying on currencies that NBG quotes per 100.

Generic conversions require matching provider, date and rate kind. They support
one direct/inverse leg or two legs through a common pivot. They do not combine
an official rate with a bank rate, mix providers, or use a future observation.
A direct or inverse observation of the pair wins; a pivot path is used only when none exists on that date. Conflicting normalized values fail, including a direct row against its inverse row. Among equal paths the conversion picks the fewest legs, then the first row by provider, pair, kind, value and nominal, so the result does not depend on row order. `bankConversion` sells the source at the
bank's buy rate and purchases the destination at its sell rate. The generic
`FXConversion.resolve` and `FXRead.conversion(pair:kind:)` reject the bank
buy and sell kinds with `invalidRequest`; use `bankResolve` or `bankConversion`.

`FXConversion.acceptedBasis(pair:quantization:)` requires an explicit
`DecimalQuantization` for the existing `ExchangeRateBasis`. It returns the exact
derivation, each evidence leg and the quantization result. The basis rate is the
quantized value; a rate that quantizes to zero fails with `precisionLoss`. `applying(to:destination:)`
produces an exact monetary quantity from the derivation, not from the quantized rate.
The basis provenance source reads `<source>:<kind>/<provider>`, with one `kind/provider` part per leg joined by `+`, for example `tbc:bankBuy/TBC+bankSell/TBC`. Its `observedAt` is the publication instant of the first leg when the provider gives one. The nominal, raw precision and other legs' instants stay in the derivation.
`acceptedBasis` and both `ExchangeRateBasis.manual` overloads take an optional `id:`; pass a stored identifier to derive an equal basis again, otherwise each call creates a new identity.
`ExchangeSelectionPolicy.allowedSource` without `:` matches the text before the first `:` of the provenance source, so `nbg` selects `nbg:officialReference/NBG`; a value with `:` must equal the whole provenance source.

Fetches and conversions never change a
ledger operation, balance, accepted rate or recorded payment.

## Manual operation rates

`ExchangeRateBasis.manual(pair:rate:date:observedAt:)` accepts either an
`ExactDecimal` or strict decimal text. A rate means destination currency units
per one source currency unit. It supports every distinct fiat pair accepted by
`Currency`, independently of source coverage. The basis records `Manual`, the
explicit financial date, optional observation time, and `manualOverride = true`.
A positive exact rate is required. An identity pair is rejected by currency code.

Use the offline Application API for an operation preview:

```swift
let date = try FinancialDate(year: 2026, month: 10, day: 4)
let preview = try OperationConversion.manual(
    Money("100", currency: .usd), to: .gel, rate: "2.71", date: date)
// preview.money is GEL 271. Attach preview.exchangeRate to the event annotations.
```

`OperationConversion.preview(_:using:)` uses the same calculation for an already
selected basis. It requires a nonzero source amount with valid entry precision.
The exact rational product is rounded once, with half-even rounding at destination
minor units. `QuantizedMoney.quantization` retains the exact product and rounding
policy. Signed movements are supported; a zero rounded movement is rejected.
The ledger uses the same calculation when it validates converted movements.

For transfers, record both the source debit and destination credit, and attach
the returned basis in `LedgerEventAnnotations.conversionRates`. Each converted
component requires the basis in its own source-to-movement direction. Inversion
is never implied. Expenses, income, refunds, and other converted components use
the same evidence contract. Correct an accepted operation through an existing
ledger replacement command with expected revisions and the new movements and
basis. Replaying that command does not add another effect. An older basis or
retained report remains immutable.

Manual conversion makes no network request and changes no provider basis,
cache, or default. Decimal text uses a period with no grouping or exponent;
future UI must normalize localized input and show the rate direction and rounded
amount. Invalid or unrepresentable input produces a validation error. This
change provides the models and API; it does not add an operation entry screen.

## Failure and privacy boundaries

The built-in transport uses ephemeral URLSession with normal HTTPS validation,
no cookies, no URL cache and no redirect following. Requests contain provider
parameters and credentials where required; they contain no account IDs,
transactions, holdings or amounts. Providers can observe the connecting IP,
user agent, requested dates and credentials. This is a direct external connection.
The central-bank feeds of Settings disclose it in a confirmation before a feed
turns on; nothing is sent while no feed is on, and a feed is read at most once a
day (a failed read counts) or on Update now. The kept feed rates cover at most
400 days before the newest rate and are dropped when the feed is turned off.

Default responses are limited to 4 MB, or 32 MB for ECB history. Requests have
bounded timeouts. JSON depth and node counts, XML input and row counts, CSV
fields, historical dates and page requests are bounded. XML entity declarations
and duplicate JSON keys are rejected. Task cancellation is checked during
fetches and streaming. No TLS exceptions are installed.

`FXError` separates missing credentials, authentication, credential-store failures, quotas, HTTP status,
malformed data, size limits, conflicts, stale evidence, missing rates and disabled
sources. Raw response bodies, full authenticated URLs and provider errors do not
enter these failures. `FXHTTPRequest.description`, its debug description, `dump` and the
reflection `Mirror` expose only the host. Avoid logging the public `url` or
`headers` properties: some provider contracts put the key in a path or query. HTTP 401 and 403 map to an authentication failure only for sources that
need a credential. A keyless source reports the HTTP status, because a block by
the provider is not a rejected key.

`FXKeychainCredentials` stores each source key in the data protection Keychain
(`kSecUseDataProtectionKeychain`, so macOS behaves like iOS) with
`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and synchronization disabled.
A locked or unavailable store, a Keychain status error and a damaged item throw
`FXError.credentialStoreUnavailable`; `unauthorized` is reserved for a key that the provider rejects.
Credential replacement and removal affect only this store's service and source
account. Round-trip tests keep their items in a temporary file Keychain through
an internal macOS initializer; see `docs/testing.md`. No protected resource,
entitlement or privacy manifest entry was added.
The future app composition must repeat the privacy review when it activates
these network services.

## Observed verification

Public native Swift requests succeeded for NBG, CBR, ECB, Frankfurter,
ExchangeRate-API Open, Federal Reserve and Treasury on 2026-10-04. Source dates
were checked separately from retrieval dates. Paid routes and both TBC variants
have contract tests; no live user key was available. Keychain persistence and
provider access from each target market have no live acceptance evidence.
See the archived OpenSpec change for regression tests and repository gate results.
