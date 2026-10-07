# Design

## Context

See proposal.md for motivation. The review file has 29 issues: 26 confirmed and three uncertain (F136, F155, F714). Each confirmed behavior fix starts from a failing public-boundary test. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit. Where the docs do not settle a rule, the conservative option is chosen: fail closed or report a gap, and never invent a rate.

Public test boundaries. Application: `FXRateService.read` with synthetic `FXRateProvider` and `FXRateCache` values, `FXRead` (properties and conversion methods), `FXQuery`, `FXCapabilities` and `FXMemoryCache` in `Tests/VeyrandiApplicationTests/Exchange`. Core: `FXConversion.resolve`, `bankResolve`, `acceptedBasis`, `applying`, `FXTable` and `ExchangeSelection.select` in `Tests/VeyrandiCoreTests/Exchange`. Timing and the worker-safety of the coalescing fetch use a gated provider (a `CheckedContinuation` that the test releases), not sleeps.

## Goals / Non-Goals

- Goal: exact, deterministic and honestly labeled rate reads: no silent future or stale rows, no cache effects on correctness, no wrong spread side.
- Non-goal: a durable cache, new providers or Integrations changes. The adapters keep stamping dates as they do now.
- Non-goal: a new public conversion-at-date API on `FXRead` (F136) or a pair-usability flag (F150). Both are documented instead.

## Decisions

### Variant-aware capabilities (F139)

The flags `supportsDate`, `supportsRange` and `rateKinds` are source-level, so they cannot be right for TBC and Frankfurter. Alternative: keep them and document. Rejected: no caller uses them, and a misleading public flag is a trap. Decision: remove the three properties from the public shape, keep `supportsHistory(variant:)` as the single history rule (the existing `validate` already uses it) and add `rateKinds(variant:)`. TBC standard gives bank buy and sell; TBC official gives the official kind; Frankfurter standard gives blended; a Frankfurter provider variant gives official. Other sources keep their single kind. The registry stays `FXSource.allCases.map(describe)`. Test boundary: `FXCapabilities`.

### Request identity and cache (F158, F154, F143, F147, F788)

The providers never read `FXQuery.currencies`, so the key of the cache and of in-flight reads is a new public `FXCacheKey` (source, period, variant) made by `FXQuery.cacheKey`. `FXRateCache` methods keep taking `FXQuery`; the memory cache derives the key. The currency set is applied only in `result()` for coverage. `FXQuery.init` upper-cases a provider variant name (the normalizer already upper-cases it, the request path lower-cases it). Alternative: key by the full query and normalize the currency set. Rejected: it still duplicates one provider response per subset.

Eviction becomes least recently used with a monotonic use counter held in the cache actor. Both `load` and `save` set the counter; the counter breaks every tie, so no decision depends on `Dictionary` order. The stale-save check moves before eviction so an ignored save never evicts. `save` ignores a table without observations when the entry has observations; an empty table is still stored when there is no entry. Alternative: ignore any "poorer" table. Rejected as undefined: poorer by rows, by dates or by currencies would each be a new product rule. The empty case is the only one the review showed. Test boundary: `FXMemoryCache` through `save` and `load`, with a table that carries distinct `retrievedAt` values and with equal ones.

### Read period bounds and coalescing (F161, F160)

`read` derives the fetch query before any request: a `.date` after `asOf` or a `.range` that starts after `asOf` throws `invalidRequest`; a range that ends after `asOf` is rebuilt with `end = asOf`. The clamped query is the cache key and the provider argument. A date before the range-start rule stays accepted (a past date is the normal case). Alternative: clamp a future date to today. Rejected: it would silently substitute today's rate for a requested date, which the spec forbids.

Coalescing: the service actor keeps `[FXCacheKey: InFlightFetch]`, where the value holds an unstructured provider task and one continuation per waiter. A reader joins an existing entry or creates one and suspends on its own continuation under `withTaskCancellationHandler`. On cancellation the reader's continuation is resumed with `CancellationError` at once, and the provider task is cancelled only when no waiter is left. When the task ends, it resumes every remaining continuation with the shared outcome and removes the entry. Awaiting the task value directly is not enough: a cancelled caller would stay suspended until the provider returns. Each caller then validates the table source, saves to the cache, and builds its own result with its own `asOf`, currencies and policy. A task shared directly would cancel every caller on one cancellation; the count avoids that. Alternative: no coalescing and document the quota cost. Rejected: the review shows per-day range fetches multiply the cost, and the actor already owns the state.

### Failure handling in `read` (F130, F137, F159)

The control flow becomes: fetch the table in a `do` block that only covers the provider call and the source check; in the `catch`, map the error, then try the cache. A returned table is saved with `try?` outside the failure path, because the cache holds public data and a save failure must not discard fresh rates (a recorded warning would need a new result field with no consumer). An error that is not an `FXError` maps to `invalidResponse`: an adapter is required to return typed errors, so an untyped one is a broken provider reply, and `transport` would invite a blind retry. `cache.load` uses `try?` so the original typed error stays the one thrown. `Task.checkCancellation()` runs after the load and before the cached result returns. Test boundary: `FXRateService.read` with a throwing cache and a throwing provider.

### UTC-stamped latest reads (F132)

The adapters for ExchangeRate-API (open and keyed), Open Exchange Rates, currencyapi, exchangerate.host and the TBC commercial variant stamp the UTC day of an instant or of the retrieval time. For a caller west of UTC that day is "tomorrow" for part of the day, so a fresh table is ruled out. `FXCapabilities` gets `stampsUTCDay(variant:)` for these sources. For a `.latest` read of such a source the cutoff is `min(max(asOf, utcDay(retrievedAt)), asOf + 1 day)`; the upper bound stops a stale cached table with a far retrieval date from widening the cutoff. Dated sources (NBG, ECB, Frankfurter, Federal Reserve and the TBC official variant) keep `asOf`, so the "next-day table" scenario of the existing spec still holds. Alternative: accept a one-day skew for all latest reads. Rejected: it would admit a real next-day NBG table. Alternative: change the adapters to stamp a local day. Rejected: the adapters do not know the user's financial date, and the docs say they must not infer it. A helper in the Application layer computes the UTC day with a Gregorian UTC calendar.

### Coverage, freshness and the read table (F135, F152, F157, F162, F150, F136)

`result()` builds one `[String: FinancialDate]` of the newest freshness date per currency in a single pass over the eligible rows, then derives stale, missing and availability from it. Availability is `unavailable` when the requested set has no covered currency, `complete` when none is missing and `partial` otherwise. `FXRead.table` holds a table rebuilt from the eligible rows (same source, `retrievedAt`, `nextUpdateAt` and `unmapped`), so a direct reader cannot pick a future row. `result()` therefore throws and moves out of the failure `catch` path.

Blended freshness: `FXEvidence.freshnessDate` is the oldest date of the non-excluded contributors, capped at `referenceDate`, for the blended kind with at least one non-excluded contributor; otherwise it is `referenceDate`. Oldest is the fail-closed choice: a blend is no fresher than its stalest input. `FXConversion.freshnessDate` is the oldest freshness date of its legs (the conversion date for identity). Eligibility stays on `referenceDate`. The age check of `FXRead.conversion` and `bankConversion` uses `freshnessDate`. Alternative: use the newest contributor. Rejected: it would label a blend fresh when only one input is.

F150: staleness stays per currency and the doc says so; conversion already fails closed with `stale` or `unavailable`. A new pair-usability field would be a speculative API. F136 (uncertain): the characterization test shows a range read converts at its end, as documented. `FXConversion.resolve` already takes any `asOf` for per-day pricing, and no caller needs it on `FXRead`; no parameter is added and the docs state the rule.

### Side-correct, deterministic generic conversion (F145, F714, F149, F151)

`resolve(kind:)` throws `invalidRequest` for `bankBuy` and `bankSell`. The existing resolver body becomes an internal function on observation rows that `bankResolve` calls with the intended kind per leg, so the intended inversion (GEL to a currency at the sell rate) stays possible only there. This also lets `bankResolve` skip building an `FXTable` per date.

Candidates are built in two tiers per date: direct rows first; triangulated paths only when no direct path exists. Direct paths must agree (a direct row and the inverse row of the same pair may both exist); a mismatch throws `conflict`, which keeps the explicit-failure rule of the spec for same-pair conflicts (F714, uncertain; the test reproduces the current conflict first). Alternative: keep the all-paths check. Rejected: rounding in a published triangle is normal and would make a valid table unusable, while a direct observation is the primary evidence. Among equal-multiplier paths, rows are sorted by a total key (provider, base, quote, kind, value, nominal, then publication fields) before path building, and the first path in that order with the fewest legs wins (F149). `FXTable` keeps the caller's observation order; only resolution sorts.

F151: `FXTable.init` stores the first `FXQuote` per identity and builds `ExactRational` multipliers only when a second row with the same identity has a different quote, so unique keys do no big-integer work. `resolve` groups the eligible rows by date once. No observation cap is added: `FXQuery` already bounds a range to 366 days and 200 currencies. These performance items are behavior-preserving; their tests pin the behavior and are green before the change (recorded in evidence.md), and the review gave no measured cost.

### Accepted basis (F134, G-x-invariants-api-14, F155, F148)

`RateProvenance` has one `source` string and the Ledger area owns it. Alternative: add structured kind and legs fields to `RateProvenance`. Rejected for this change: it widens a shared Ledger model for one producer. Decision: `acceptedBasis` writes the source as `"<sourceId>:<kind>:<provider>[+<provider>]"` (for example `tbc:bankBuy+bankSell:TBC`, or `nbg:officialReference:NBG`), with legs listed in path order, and sets `observedAt` from the first leg's publication instant when one exists. The format is built in one place (`FXConversion.provenanceSource`). `ExchangeSelection` matches `preferredSource` against the text before the first `:` or, when the policy value contains a `:`, against the full string, so a policy of `nbg` matches. The one-line change in `ExchangeSelection.swift` is the only edit outside the owned directories and is listed in the proposal.

`acceptedBasis` and `ExchangeRateBasis.manual` get an optional `id:` parameter with the same default as the initializer (F155, uncertain; the test shows two derivations of equal inputs differ, and the parameter is a default argument, so no call site changes). `OperationConversion.manual` is Application-facing and unchanged: its basis is transient. When the quantized multiplier is not positive, `acceptedBasis` throws `DomainValidationError.precisionLoss` before building the basis (F148). The doc states that `applying(to:)` is exact and that the basis rate is the quantized value shown in `FXAcceptedBasis.quantization`. No minimum digit count is added; the explicit quantization is the caller's decision by the existing spec.

## Risks / Trade-offs

- [Coalescing adds actor state] -> The state is one dictionary with a count; tests use a gated provider and cover waiter cancellation.
- [Provenance string format is parsed by `ExchangeSelection`] -> The format is built in one function and the selection test covers it; a structured field can replace it when the Ledger area changes `RateProvenance`.
- [UTC rule widens the cutoff by at most one day for six sources] -> The bound is explicit and the next-day NBG scenario has a test.
- [Direct-first conversion hides a conflicting triangle] -> Same-pair conflicts still throw; the triangle is only a fallback.

## Open Questions

None that change what is built.
