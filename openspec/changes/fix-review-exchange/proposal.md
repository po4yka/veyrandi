# Proposal

## Why

A code review of the exchange area (the FX domain in VeyrandiCore and the rate service, cache and queries in VeyrandiApplication) produced 29 findings, 26 confirmed and 3 uncertain. The most serious ones show that a fresh successful rate table can be ruled out as "future" for users west of UTC, that stale-rate rejection and the staleness flags are untested, and that the stored accepted-basis provenance cannot tell an official rate from a bank-derived cross rate. Other findings show a cache that is keyed by an unused field and evicts at random, a read that spends provider requests on future days, and generic conversion APIs that can pick the wrong side of a bank spread.

## What Changes

- Make source capabilities depend on the variant: the rate kinds and the history flag of TBC and Frankfurter follow the selected variant. **BREAKING**: remove the source-level `supportsDate`, `supportsRange` and `rateKinds` properties; no caller uses them. (F139)
- Key the rate cache and request identity on source, period and variant, not on the currency set; canonicalize provider variant names; evict the least recently used entry with a stable tie-break; never replace a non-empty cached table with an empty one. (F158, F154, F143, F147)
- Reject a date or range read that starts after the caller's financial date, clamp a range end to that date before any request, and coalesce concurrent identical reads. (F161, F160)
- Treat a cache write failure as non-fatal after a successful fetch, map an unknown provider error to a safe typed error without masking it by a cache failure, and re-check cancellation after the cache load. (F130, F137, F159)
- Compare UTC-stamped latest rates against a UTC-aware cutoff so that a fresh table is not ruled out as future. (F132)
- Compute staleness in one pass, from the oldest non-excluded contributor of a blended rate; report `unavailable` when no requested currency is covered; keep only rows up to the cutoff in `FXRead.table`. (F135, F152, F157, F162)
- Document that `stale` is per currency and that conversions from `FXRead` resolve at the cutoff. (F150, F136)
- Make generic conversion deterministic and side-correct: reject `bankBuy` and `bankSell` in the generic path, prefer a direct observation over a triangulated path, choose among equal paths by a total order, and avoid repeated big-integer work in `FXTable` and bank resolution. **BREAKING**: `FXConversion.resolve` and `FXRead.conversion` throw `invalidRequest` for bank kinds. (F145, F714, F149, F151)
- Make the accepted basis carry rate kind and all leg providers in its provenance, match a preferred source by source identifier, accept an explicit entity identifier, and report a rate that quantizes to a non-positive value as a precision loss. (F134, G-x-invariants-api-14, F155, F148)
- Add the missing service, read-conversion, query, capability and cache tests. (F144, F786, F787, F788)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `currency-rate-sources`: ADDED requirements for variant-aware capabilities, a bounded deterministic rate cache, bounded and coalesced reads, cache-failure isolation, UTC-stamped latest rates, per-currency coverage and freshness, a cutoff-filtered read table, deterministic side-correct conversion and an accepted basis with full provenance.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Exchange/` and `Sources/VeyrandiApplication/Exchange/`, and tests in `Tests/VeyrandiCoreTests/Exchange/` and `Tests/VeyrandiApplicationTests/Exchange/`. One small mechanical edit outside the owned directories: `ExchangeSelectionPolicy.preferredSource` in `Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift` must match the source identifier of an accepted-basis provenance (task 21.2). The Integrations adapters are not changed: the UTC rule is applied in the application layer. Docs: `docs/currency-rate-integrations.md` and `docs/currency-rate-source-research.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site directly.
