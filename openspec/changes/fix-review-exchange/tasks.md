# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-exchange` worktree. Application tests are in `Tests/VeyrandiApplicationTests/Exchange` and Core tests in `Tests/VeyrandiCoreTests/Exchange`; use the focused command `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter '<Suite>'`. Order notes: group 2 (cache key) comes before groups 4 to 7; group 8 (clamped query) and group 16 (throwing `result`) change the shape of `read`, so groups 9 to 11 are written against that shape; group 13 (freshness date) is used by group 17. Performance items (groups 14, 27) cannot be red; their tests pin behavior and are green before and after, which evidence.md records.

## 1. F139 Variant-aware capabilities

- [x] 1.1 Add `FXCapabilitiesTests` in the Application tests: TBC standard has no history and kinds bank buy and bank sell; TBC official has history and only the official kind; Frankfurter standard is blended and a provider variant is official; `validate` still throws `unsupported` for a TBC standard date read. Red: `rateKinds(variant:)` does not exist (compile failure only), so the red state is the missing API.
- [x] 1.2 Remove `supportsDate`, `supportsRange` and `rateKinds` from `FXCapabilities`, add `rateKinds(variant:)` and a private latest-only rule behind `supportsHistory(variant:)`. Check: focused `FXCapabilitiesTests` and `FXServiceTests` pass and `rg "supportsDate|supportsRange" Sources Tests docs` finds nothing.

## 2. F158 Cache key without the currency set

- [x] 2.1 Add a test in `FXCacheTests`: save a table for a query with currencies USD and GEL, make the provider fail, read with currencies USD, GEL and EUR, and expect cache origin with EUR missing; also expect that two queries that differ only in currencies use one cache slot (capacity one, no eviction). Red.
- [x] 2.2 Add public `FXCacheKey` (source, period, variant) and `FXQuery.cacheKey`; key `FXMemoryCache` on it. Check: focused `FXCacheTests` and `FXServiceTests` pass.

## 3. F154 Provider variant case

- [x] 3.1 Add tests in `FXQueryTests`: `.provider("ecb")` and `.provider("ECB")` produce equal `variant` and `cacheKey`; a name with a digit or space still throws `invalidRequest`. Red: the two variants differ.
- [x] 3.2 Upper-case the provider name in `FXQuery.init`. Check: focused `FXQueryTests` and the Integrations Frankfurter tests (`swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'FX'`) pass.

## 4. F788 Cache eviction and never-downgrade tests

- [x] 4.1 Add `FXCacheTests` cases: capacity 0 and 1001 throw `invalidRequest`, 1 and 1000 are accepted; a table of another source throws `invalidResponse`; an older table does not replace a newer one; eviction removes the oldest entry when the capacity is reached and not when an existing key is overwritten. These tests describe current behavior and are expected to be green; record that. The ignored-older-save case with a full cache is red until group 5.
- [x] 4.2 No production change; check: the cases above pass on unchanged code except the one named, which group 5 fixes.

## 5. F143 Deterministic least-recently-used eviction

- [x] 5.1 Add `FXCacheTests` cases: three entries with equal `retrievedAt`, load the first, save a fourth into capacity three, and expect the second-oldest unused entry to be the victim, repeated 50 times with fresh caches; an ignored older save into a full cache evicts nothing. Red.
- [x] 5.2 Add a use counter to `FXMemoryCache`, update it in `load` and `save`, evict the lowest counter, and check the stale-save rule before eviction. Check: focused `FXCacheTests` pass.

## 6. F147 Empty table does not replace evidence

- [x] 6.1 Add tests: a non-empty cached table followed by a newer empty table for the same key still loads as non-empty; an empty table is stored when no entry exists; through `FXRateService.read`, an empty successful fetch returns the empty network result and a later failed refresh falls back to the non-empty table. Red.
- [x] 6.2 Skip the replacement in `FXMemoryCache.save` when the new table has no observations and the entry has some. Check: focused `FXCacheTests` and `FXServiceTests` pass.

## 7. F160 Coalesced identical reads

- [x] 7.1 Add tests with a gated counting provider: two concurrent identical reads call `fetch` once and both return the table; two reads with different currency sets and the same key also call it once; a read with a different variant calls it again; cancelling one of two waiters leaves the other result intact; cancelling both cancels the provider task. Red: the count is two.
- [x] 7.2 Add the in-flight map with waiter counts to `FXRateService` and join it from `read`. Check: focused `FXServiceTests` pass, and `swift build -Xswiftc -warnings-as-errors` shows no concurrency warning.

## 8. F161 Future dates and ranges

- [x] 8.1 Add tests with a recording provider: a `.date` after `asOf` and a `.range` starting after `asOf` throw `invalidRequest` with zero provider calls; a range ending after `asOf` reaches the provider clamped to `asOf` and is cached under the clamped key; a date equal to `asOf` is accepted. Red.
- [x] 8.2 Derive the fetch query in `FXRateService.read` before the provider call and use it as provider argument and cache key. Check: focused `FXServiceTests` pass.

## 9. F130 Cache save failure

- [x] 9.1 Add a test with a cache whose `save` throws and whose `load` returns an older table: the read returns the fresh network table with origin network and no refresh error. Red: it returns the older cached table with a refresh error.
- [x] 9.2 Move the save out of the fetch `do` block and make it non-fatal. Check: focused `FXServiceTests` pass.

## 10. F137 Unknown errors and failing cache load

- [x] 10.1 Add tests: a provider that throws an untyped error with no cache entry throws `invalidResponse`; a provider that throws `quotaExceeded` with a cache whose `load` throws still throws `quotaExceeded`. Red: the first throws `transport` and the second throws the cache error.
- [x] 10.2 Map non-`FXError` errors to `invalidResponse` and use `try?` for the fallback load. Check: focused `FXServiceTests` pass. Update the error paragraph in `docs/currency-rate-integrations.md`.

## 11. F159 Cancellation during the cache fallback

- [x] 11.1 Add a test with a failing provider and a cache whose `load` awaits a gate: cancel the read while the load waits, release the gate, and expect `CancellationError`, not a cached result. Red.
- [x] 11.2 Add `Task.checkCancellation()` after the load. Check: focused `FXServiceTests` pass.

## 12. F132 UTC-stamped latest reads

- [x] 12.1 Add tests: for `exchangeRateOpen`, `currencyAPI` and `tbc` standard, rows stamped 5 October with `retrievedAt` 02:00 UTC on 5 October and `asOf` 4 October are eligible (availability complete); rows stamped 6 October are not; for `nbg` a row dated one day after `asOf` stays excluded; `tbcOfficial` and a `.date` period keep `asOf`. Add `FXCapabilities` cases for `stampsUTCDay(variant:)`. Red: the first case is unavailable.
- [x] 12.2 Add `stampsUTCDay(variant:)` to `FXCapabilities` and the bounded cutoff rule to `FXRateService.result`. Update the date paragraph of `docs/currency-rate-integrations.md`. Check: focused `FXServiceTests` and `FXCapabilitiesTests` pass.

## 13. F135 Blended freshness

- [x] 13.1 Add Core tests for `FXEvidence.freshnessDate` (blended with an old non-excluded contributor, with only excluded contributors, with none, and a non-blended kind) and `FXConversion.freshnessDate` (oldest leg). Add an Application test where a blended row dated today with a ten-day-old contributor makes the currency stale. Red.
- [x] 13.2 Add `FXEvidence.freshnessDate` and `FXConversion.freshnessDate`; use them for staleness in `FXRateService.result`. Check: focused `FXConversionTests` and `FXServiceTests` pass. Add the policy sentence to `docs/currency-rate-source-research.md`.

## 14. F152 Single-pass staleness

- [x] 14.1 Add a test with 3 currencies and rows on several dates that pins `staleCurrencies`, `missingCurrencies` and a partly covered set. Green before the change; the cost is not measured by a test.
- [x] 14.2 Replace the per-currency filter with one pass that builds a currency-to-newest-freshness dictionary. Check: the test from 14.1 and `FXServiceTests` pass unchanged.

## 15. F157 Availability for disjoint coverage

- [x] 15.1 Add tests: a table with only USD and EUR rows read for RUB and GEL is `unavailable` with both missing; RUB, USD and GEL with RUB missing is `partial`; all covered is `complete`. Red: the first case is `partial`.
- [x] 15.2 Derive availability from the intersection of the requested and covered currencies. Check: focused `FXServiceTests` pass. Update the availability sentence in `docs/currency-rate-integrations.md`.

## 16. F162 Cutoff-filtered read table

- [x] 16.1 Add a test: a provider table with rows after `asOf` gives a read whose `table.observations` holds only rows up to the cutoff, and keeps `source`, `retrievedAt`, `nextUpdateAt` and `unmapped`. Red.
- [x] 16.2 Rebuild the table from the eligible rows in `result()`, make `result()` throwing, and call it outside the fetch `do` block. Check: focused `FXServiceTests` pass.

## 17. F786 Read-conversion tests

- [x] 17.1 Add `FXReadConversionTests` for `conversion` and `bankConversion`: age 0, exactly `maximumAgeDays` and one day more with `allowsStale` false (the last throws `stale`) and true; a bank cross case where one leg date is older; a blended row with an old contributor fails as stale. The age cases are green on the current code except the blended one (red until group 13).
- [x] 17.2 Use `freshnessDate` in `FXRead.validate`. Check: focused `FXReadConversionTests` pass.

## 18. F136 Range reads convert at the range end (uncertain)

- [x] 18.1 Add a test: a range read whose table has an earlier day with a different rate converts at the newest eligible day at or before the range end, and `FXConversion.resolve` with an explicit earlier `asOf` returns the earlier rate. Expected green: it documents the behavior and shows the per-day path; if a reproducible wrong-date result appears, stop and replan. Result: not reproduced; the test is green on current code and is kept as coverage.
- [x] 18.2 Document in `docs/currency-rate-integrations.md` that `FXRead` conversions resolve at the cutoff and that per-day pricing uses `FXConversion.resolve` with an explicit date. No code change. Check: `git diff --check` and the link check of `./tools/check.sh` pass at the end.

## 19. F148 Quantized rate that is not positive

- [x] 19.1 Add Core tests in `FXAcceptedBasisTests`: a multiplier of 1/3000 at scale 2 throws `precisionLoss`; scale 6 succeeds; `applying(to:)` stays exact for the same conversion. Red: the error is `invalidValue("exchange rate")`.
- [x] 19.2 Check the quantized value in `acceptedBasis` and throw `DomainValidationError.precisionLoss`. State in `docs/currency-rate-integrations.md` that `applying(to:)` is exact and the basis rate is the quantized value. Check: focused `FXAcceptedBasisTests` pass.

## 20. F134 Accepted-basis provenance

- [x] 20.1 Add Core tests: the provenance of an official NBG rate, a TBC bank buy and sell cross, and a pivot cross differ and name the kind and every leg provider; `observedAt` is the first leg's publication instant when present and nil otherwise. Red.
- [x] 20.2 Add `FXConversion.provenanceSource` and use it in `acceptedBasis` with `observedAt`. Update the accepted-basis paragraph of `docs/currency-rate-integrations.md` and remove the "exceeds provenance fields" sentence from `docs/currency-rate-source-research.md` if it is now false. Check: focused `FXAcceptedBasisTests` pass.

## 21. G-x-invariants-api-14 Preferred source matches accepted bases

- [x] 21.1 Add a Core test that selects an accepted NBG basis with `ExchangeSelectionPolicy(preferredSource: "nbg")` and with the full provenance string, and does not select it with `"cbr"`. Red: "nbg" selects nothing.
- [x] 21.2 Match `preferredSource` in `ExchangeSelection.select` against the text before the first `:` unless the policy value contains `:`. Check: focused `FXAcceptedBasisTests` and the existing `ExchangeSelection` tests pass.
- [x] 21.3 Document the rule in `docs/currency-rate-integrations.md`. Check: `rg preferredSource docs` shows one consistent description.
- [x] 21.4 Confirm no other code builds a provenance source for an FX basis: `rg "RateProvenance\(source" Sources` lists only manual rates and `FXConversion.provenanceSource`.

## 22. F155 Stable basis identifier (uncertain)

- [x] 22.1 Add a Core test: accepting the same conversion twice without an identifier gives unequal bases (documents the cause); with the same `id:` both are equal; `ExchangeRateBasis.manual` behaves the same. Red for the `id:` cases (compile failure only).
- [x] 22.2 Add an `id:` parameter with the default `EntityID()` to `acceptedBasis` and both `ExchangeRateBasis.manual` overloads. Check: focused `FXAcceptedBasisTests` and `OperationConversionTests` pass.

## 23. F150 Per-currency staleness versus pair usability

- [x] 23.1 Add an Application test: with `asOf` 10 and limit 4, USD has rows on days 7 and 2 and EUR has rows on days 9 and 2, so the only date with both legs is day 2; `stale` is false, `staleCurrencies` is empty and a EUR to USD conversion throws `stale`; with only USD day 7 and EUR day 9 there is no common date and the conversion throws `unavailable`. Expected green: it pins the documented rule.
- [x] 23.2 Document in `docs/currency-rate-integrations.md` that `stale` and `staleCurrencies` are per currency and that conversion applies the same-date rule. Check: `git diff --check`.

## 24. F149 Deterministic equal-path choice

- [x] 24.1 Add Core tests: two providers publish equal USD/GEL rows (and a two-leg pivot tie) in both row orders, 20 shuffles each; the chosen provider and legs are the same. Red on some shuffles.
- [x] 24.2 Sort rows by the total key before building paths and pick the first path by fewest legs and key order. Check: focused `FXConversionTests` pass.

## 25. F714 Direct observation over triangle (uncertain)

- [x] 25.1 Add Core tests: a table with a direct USD/EUR row and a USD/GEL plus EUR/GEL triangle with a different multiplier resolves to the direct row; a direct row and its inverse row with different multipliers still throws `conflict`; without a direct row the triangle is used. Red for the first case (it throws `conflict` today).
- [x] 25.2 Build direct candidates first and triangulate only when none exists. Check: focused `FXConversionTests` pass.

## 26. F145 Generic conversion with bank kinds

- [x] 26.1 Add Core tests: `resolve(kind: .bankBuy)` and `.bankSell` throw `invalidRequest` in the direct and the reverse direction; `bankResolve` keeps its existing results (GEL to USD uses the sell rate; USD to GEL the buy rate; cross uses buy then sell); an Application test shows `FXRead.conversion(pair:kind:)` also throws. Red.
- [x] 26.2 Reject the bank kinds in the public `resolve`, move the resolver into an internal function and call it from `bankResolve`. Update the bank paragraph of `docs/currency-rate-integrations.md` ("rejects" instead of "disables cross"). Check: focused `FXConversionTests` and `FXReadConversionTests` pass.

## 27. F151 Table construction and resolution work

- [x] 27.1 Add Core tests that pin behavior: a conflict between same-key rows with different nominals but equal rational still passes; a real conflict still throws; a table of 400 dates by 40 currencies resolves to the newest date with both legs and `bankResolve` skips a newer date that lacks a leg. Green before the change.
- [x] 27.2 Keep the first quote per identity and compute rationals only when a second quote differs; group eligible rows by date once in `resolve`; make `bankResolve` use the internal resolver on row groups instead of building an `FXTable` per date. Check: the tests from 27.1 and `FXConversionTests` pass unchanged.

## 28. F144 Remaining service, query and capability test gaps

- [x] 28.1 Add the cases not covered by groups 1 to 27: `FXQuery` range of 365 days accepted and 366 days rejected with `resourceLimit` (boundary as coded: more than 365 days between start and end), empty and 201-element currency sets rejected, `.provider` with a source other than Frankfurter rejected, `tbcOfficial` with another source rejected; `FXCapabilities.validate` source mismatch throws `invalidRequest` and a latest-only history read throws `unsupported` before any provider call; a disabled source throws `sourceDisabled` even with a cache entry; duplicate providers throw `conflict`.
- [x] 28.2 No production change expected; check: focused `FXQueryTests`, `FXCapabilitiesTests` and `FXServiceTests` pass. Any red result is a new finding and must be reported, not weakened.

## 29. F787 FXRateService staleness and policy assertions

- [x] 29.1 Extend `FXServiceTests`: assert `staleCurrencies == ["EUR"]` and the availability in the mixed-freshness test; add age exactly `maximumAgeDays` (not stale) and one day more (stale); `.date` and `.range` cutoff clamping with a row after the cutoff; `allowsOfflineCache == false` throws the transport error even with a cache entry; `FXReadPolicy` rejects -1 and 3661.
- [x] 29.2 No production change expected beyond groups 1 to 28; check: focused `FXServiceTests` pass.

## 30. F160 Prompt cancellation of a coalesced reader

- [x] 30.1 Change the cancel test: with the gate closed and a second reader waiting, cancelling the first reader finishes it with `CancellationError` at once, the provider is not cancelled and the second reader still gets the table. Replace the time-based negative waits with a joined-waiter count (`FXRateService.waiterCount(for:)`); the 300 ms wait stays only as a positive-wait backstop. Red: the cancelled reader waits for the gate.
- [x] 30.2 Give each waiter its own continuation in the in-flight map; `leaveFlight` resumes it with `CancellationError` and cancels the provider task only when no waiter is left. Check: focused `FXCoalescingTests` pass in repeated runs.

## 31. Integration checks

- [ ] 31.1 Run the full suite: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40` and record the pass count in evidence.md.
- [ ] 31.2 Format changed Swift files with `xcrun swift-format format -i <files>`, then run `./tools/lint.sh` and fix every finding.
- [ ] 31.3 Run `./tools/openspec.sh validate fix-review-exchange --strict --no-interactive`, then run `./tools/check.sh` and `git diff --check`; confirm no `.skip`, `.disabled` or placeholder test was added.
