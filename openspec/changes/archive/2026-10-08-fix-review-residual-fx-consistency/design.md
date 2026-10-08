# Design

## Context

See proposal.md for the motivation. At HEAD the service maps a provider error with `error as? FXError ?? .invalidResponse`, so a typed `FXError` reaches the caller unchanged, and `FXRead.refreshError` holds the same value. `FXRateService.read` writes the cache in one place, after a successful fetch. `FXMemoryCache.save` rejects a table of another source, ignores an older table and does not let an empty table replace an entry that has observations. `FXQuery.cacheKey` is `(source, period, variant)`.

## Decisions

- F169 remainder: no source change unless a test turns red. The mapping is correct because `FXProviderClient.fetch` and the credential reader already throw `FXError`. The tests use a stub provider that throws `credentialStoreUnavailable`, with and without a cached table, and one that throws `unauthorized`, so a future change to the mapping cannot merge the two. A mutation of the service (map the credential store error to `unauthorized`) must turn the tests red; the evidence records it.
- Cache write paths: the service has one write path, and the cache has three guards. The tests drive the public service with a recording cache for the "no save call" scenarios, and with `FXMemoryCache` for the "later failed refresh still serves the good table" scenarios. The empty-table guard stays inside the cache. The service does not skip the save of an empty table, because an adapter can then store a first empty result, and the cache contract already covers the replacement case. A second guard in the service would duplicate the cache rule and need a load before every save.
- F158: already fixed by commit `689c584` and covered by the cache tests "queriesThatDifferOnlyInCurrenciesShareOneSlot" and "offlineFallbackServesAWiderCurrencySet" and the coalescing test "readsThatDifferOnlyInCurrenciesShareOneFetchAndKeepTheirOwnCoverage". No new test and no new rule. The spec requirement "Canonical rate query identity" states the rule.
- Spec contradiction: `financial-values` "Direct exchange quote precedence" owns the rule, and `ExchangeSelection.select` implements it. The `planning-models` requirement is modified to refer to it and to state both outcomes: a direct quote wins over a non-reciprocal inverted quote of the same date, and unequal quotes of one orientation on one date conflict. The investigation found that a funding or forecast read cannot hold two rates for one ordered pair (`FundingArithmetic.validateRates` rejects a second one as `duplicateIdentity`), so a same-orientation conflict cannot occur at funding evaluation. It occurs where several rates for one pair are allowed: the calculation context used by goal progress. The requirement states both facts and keeps the scenario name "Conflicting same-day pair", which the MODIFIED rule requires, with the context case as its content. The existing funding test covers the direct-wins outcome. New tests cover the duplicate-pair rejection in the funding read and, in goal progress, direct precedence and the same-orientation conflict. `docs/financial-engines.md` says "two same-day rates that disagree fail with `conflict`", which is too wide, so the sentence is corrected.
- Public test boundary: `FXRateService.read` for the FX items, and `FundingEngine.evaluate` for the funding item.

## Risks / Trade-offs

The tests for existing behavior pass on first run. Their red evidence is a mutation of the guard under test, run once and reverted before the commit. A mutation shows that the test can fail; it does not replace a red test for new behavior, and the evidence says which rows are mutation rows.

## Migration Plan

None. The app is unpublished. Rollback is reverting the commits.
