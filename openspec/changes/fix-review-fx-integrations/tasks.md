# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. A test-gap group has test tasks only. All commands run in the `fix-fx-integrations` worktree. Focused test command: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter '<Suite>'`. Test files are under `Tests/VeyrandiIntegrationsTests/Exchange/` and sources under `Sources/VeyrandiIntegrations/Exchange/`.

Coupling: implement group 6 (the limits constant) before group 1, because the CSV change reads it. Groups 2, 4, 8, 32, 33, 34, 35 and 36 share the request-span and Treasury changes; write their tests together so all are red first, then implement the span, Federal Reserve and Treasury changes in one slice. Group 10 creates the `URLProtocol` stub and the internal transport initializer that groups 11 and 12 reuse. Group 23 adds `FXError.credentialStoreUnavailable` in `VeyrandiCore`. Commit each group or coupled slice separately.

## 1. F177 CSV quadratic work

- [x] 1.1 Add a test in `FXParsingTests.swift` (`@testable import`): `FXCSV.parse` of one line of 200,000 non-ASCII characters throws `resourceLimit` in under two seconds (measure with `ContinuousClock`); a quoted field with an embedded comma, newline and doubled quote, CRLF rows and a final row without a newline still parse. Red: the first case takes many seconds.
- [x] 1.2 Parse over `data.utf8` with integer counters for field bytes and rows (design: Single place for limits). Check: `FXParsingTests` passes.

## 2. F165 Treasury range

- [x] 2.1 Add tests in `FXTreasuryTests.swift`: a 60-day Treasury range sends exactly one request when the first page is the last page, with filter `record_date:gte:<start>,record_date:lte:<end>`; a two-page range sends two; a 366-day range with budget 1 works; a date read with `maximumRequests = 1` fails with `resourceLimit` before any request. Red: the range sends 120 requests or fails the budget.
- [x] 2.2 Add the `FXRequestSpan` type, make Treasury ranges use one windowed query with pagination and add the minimum-cost budget pre-check (design: Request spans). Check: `FXTreasuryTests` and `FXTreasuryPaginationTests` pass.

## 3. F196 Future range days

- [x] 3.1 Add tests in `FXRangeTests.swift`: with the clock on 2026-10-04 an NBG range 2026-10-01...2026-10-24 requests days up to 2026-10-05 only; a range that starts on 2026-10-10 returns an empty table with no request; a failure on one day throws and returns no table. Red: all 24 days are requested.
- [x] 3.2 Clamp the span end to the UTC day of the clock plus one day and return an empty table for an empty span. Check: `FXRangeTests` passes.
- [x] 3.3 Review correction: add `sourcesThatCannotPublishAheadStopAtTheRetrievalDay` (Open Exchange Rates, currencyAPI, exchangerate.host, Frankfurter; clock 2026-10-04, range 2026-10-03...2026-10-08 sends two requests). Red: five or six requests. Clamp to the UTC retrieval day for every source except NBG and CBR, which keep the plus one day.

## 4. F175 Unmapped period filter

- [x] 4.1 Add a test in `FXTreasuryTests.swift`: a Treasury range read whose fixture holds a snapshot before the range start with an unmapped label returns no unmapped entry with a date outside the range; a latest read keeps unmapped entries only for the latest date. Red: older unmapped entries survive.
- [x] 4.2 Apply one period predicate to observations and unmapped entries in `filtered` (design: Unmapped evidence period). Check: `FXTreasuryTests` passes.

## 5. F199 Next-day publication

- [x] 5.1 Add tests in `FXRangeTests.swift`: with the clock on 2026-10-03 an NBG latest read whose table is dated 2026-10-04 sends a second request for the day before that date, 2026-10-03 (`date=2026-10-03`), and returns both dates; a CBR latest read does the same with `date_req=03/10/2026`; a latest table dated 2026-10-03 sends one request; with `maximumRequests = 1` the extra request fails with `resourceLimit`. Red: one request and a future-only table.
- [x] 5.2 Add the follow-up dated read for NBG and CBR latest reads (design: Next-day publication). Check: `FXRangeTests` passes. Add the Application-area hand-off to the notes in evidence.md.

## 6. F179 Duplicated size limits

- [x] 6.1 Add tests in `FXParsingTests.swift`: `FXResponseLimit.bytes(for:)` is 32,000,000 for ECB and 4,000,000 for every other source; a 4,000,001-byte response fails for NBG and a 4,000,001-byte ECB response does not fail the size check. Red: the symbol is missing.
- [x] 6.2 Add `FXResponseLimit` and use it in `FXLiveProviders`, `check()`, `FXJSONParser`, `FXXMLRates` and `FXCSV`. Check: `rg '4_000_000|32_000_000' Sources/VeyrandiIntegrations` shows only the definition and the `FXTransportLimits` default; contract tests pass.
- [x] 6.3 Review correction: add `standardLimitHasOneSource` in `FXTransportTests.swift` (the `FXTransportLimits` default and `FXResponseLimit.standard` both equal `FXTransportLimits.standardMaximumBytes`). Red: the symbol does not exist. Add the public constant and make `FXResponseLimit.standard` and the default argument read it.

## 7. F204 Keyless 401 and 403

- [x] 7.1 Change `safeHTTPFailures` in `FXContractTests.swift`: NBG (keyless) with 401 and 403 expects `.http(status)`; a keyed source (currencyAPI with the fixture credential) with 401 and 403 expects `.unauthorized`. Red: NBG returns `unauthorized`.
- [x] 7.2 Map 401 and 403 to `unauthorized` only when `FXCapabilities.requiresCredential` is true. Check: `FXContractTests` passes.

## 8. F188 Federal Reserve dated reads

- [x] 8.1 Add tests in `FXRangeTests.swift` with a live-shaped CSV fixture: a `.date` read for Saturday 2026-10-03 sends `from=2026-09-23&to=2026-10-03` and returns the 2026-10-02 observation; a 30-day `.range` with budget 4 sends one request with the range as `from` and `to`; a window with no rows returns an empty table. Red: the request has `from == to` and the table is empty.
- [x] 8.2 Build Federal Reserve requests from the span: 10-day window for a day, the range for a span; `filtered` selects the latest observation at or before the date. Check: `FXRangeTests` passes. Update the periods text for `federalReserve` in `docs/currency-rate-integrations.md`.

## 9. F205 Request redaction

- [x] 9.1 Add a test in `FXRequestShapeTests.swift`: for a keyed request (exchangeRatePaid path key, exchangeRateHost query key, currencyAPI header key) `dump`, `String(reflecting:)`, `"\(request)"` and `String(describing: Mirror(reflecting: request).children)` contain neither the key nor the full URL. Red: `dump` and `String(reflecting:)` print them.
- [x] 9.2 Add `CustomDebugStringConvertible` and `CustomReflectable` with empty children and the host-only text. Check: `FXRequestShapeTests` passes. Update the redaction sentence in `docs/currency-rate-integrations.md`.

## 10. F790 Transport and Keychain tests

- [x] 10.1 Add `FXTransportTests.swift` with a `URLProtocol` stub and `@testable import`: scheme `http`, userinfo and an explicit port throw `invalidRequest` and reach no stub request; a 302 with a Location header returns status 302 and the target gets no request; `Content-Length` over the limit throws `responseTooLarge`; a chunked body that passes the limit throws `responseTooLarge`; a body at exactly the limit succeeds; a cancelled task throws `CancellationError`. These pass or fail on the current byte-iterating code; record which. Add the internal `FXURLSessionTransport.init(limits:configuration:)` so the stub class can be injected.
- [x] 10.2 Add `FXKeychainTests.swift` with a unique service name per test and cleanup: save, read, replace and remove round trips (internal `dataProtection: false`); a missing item returns nil; an invalid credential throws `invalidRequest`; items for two sources do not collide; the production query holds `kSecUseDataProtectionKeychain == true`, `kSecAttrSynchronizable == false` and the this-device-only accessibility. Group 23 adds the status-mapping tests. Done without the data-protection and accessibility assertions: the legacy macOS keychain used by the unsigned test host does not store `kSecAttrAccessible` (read back as nil), so those assertions belong to group 24 with the `kSecUseDataProtectionKeychain` change; this group asserts the stored item is not synchronized.

## 11. F206 Session invalidation

- [x] 11.1 Add a test in `FXTransportTests.swift`: after a transport is released, its session is invalidated (observable through the hook or weak reference chosen in the design). Red: the session stays alive.
- [x] 11.2 Add `deinit { session.finishTasksAndInvalidate() }` and make `FXLiveProviders.all()` share one transport per distinct limit. Check: `FXTransportTests` passes; a test shows `all()` builds two transports.

## 12. F178 Chunked body reading

- [x] 12.1 Add a test in `FXTransportTests.swift`: a 3,000,000-byte body arrives in 64 KB chunks and is returned whole within two seconds; cancellation during a long body throws `CancellationError`; overflow cancels the task after the limit and does not buffer the rest. Red: the per-byte loop is slow or exceeds the time bound in debug builds; record the number.
- [x] 12.2 Replace `session.bytes` with the per-task delegate design (redirect refusal, declared length, chunk cap) and the fallback if needed. Check: `FXTransportTests` passes.
- [x] 12.3 Review correction: add tests for a cancel before `start`, a completion before `start` and 50 immediate cancellations. Red: the collector had no `cancel`, and its plain continuation field dropped an outcome that came before `start`. Replace the field with a lock-protected state machine (idle, waiting, finished) where the first outcome wins and `start` delivers an earlier outcome; `onCancel` calls `cancel()` on the collector before it cancels the task. Check: `FXTransportTests` passes.

## 13. F789 Error bodies and dated requests

- [x] 13.1 Add `FXProviderErrorTests.swift`: a parametrized test with one body per mapped identifier (`invalid-key`, `101`, `102`, `401` to unauthorized; `quota-reached`, `104`, `429` to quotaExceeded; `unsupported-code` to unsupported; `success:false` and `result:error` with an unknown identifier to invalidResponse). Add dated-request-shape tests in `FXRequestShapeTests.swift` that capture the URL for CBR (`date_req=DD/MM/YYYY`), ExchangeRate-API history (path `/history/USD/2026/10/1`), Open Exchange Rates (`/historical/2026-10-01.json`), Federal Reserve, Treasury, ECB (`eurofxref-hist.xml`), NBG, Frankfurter, currencyAPI and exchangeRateHost. Add an ECB range filter test and a multi-day range merge test. Group 13 tests pass on current code unless noted; record any red.

## 14. F172 In-body error identifiers

- [x] 14.1 Add cases to the group 13 parametrized test: `inactive-account` to unauthorized, `plan-upgrade-required` to unsupported, `no-data-available` to unavailable. Red: all three give `invalidResponse`.
- [x] 14.2 Extend `providerError`. Check: `FXProviderErrorTests` passes.

## 15. F166 ExchangeRate-API history

- [x] 15.1 Add a history fixture shaped like the documented response (`result`, `documentation`, `terms_of_use`, `year`, `month`, `day`, `base_code`, `conversion_rates`) and tests in `FXGoldenTests.swift`: a `.date(2026-10-01)` read returns EUR 0.9 dated 2026-10-01 with no publication instant and date role observation; year/month/day that differ from the request fail with `invalidResponse`; a 3-day range merges 3 dates. Red: `invalidResponse` for the missing timestamp.
- [x] 15.2 Add the `history` decoder used when `requestedDate != nil` for `exchangeRatePaid`. Check: `FXGoldenTests` passes. Add the history fixture note to `docs/currency-rate-source-research.md`.

## 16. F168 Dated read later than requested

- [x] 16.1 Add tests in `FXContractTests.swift`: dated Open Exchange Rates, exchangerate.host and currencyAPI reads for 2026-10-01 with a payload stamped on 2026-10-02 fail with `invalidResponse`; a payload stamped 2026-09-30 is accepted and keeps its date; a payload stamped late on the requested day is accepted. Red: the first case returns an empty table.
- [x] 16.2 Compare the response date with `requestedDate` in `standard`, `exchangeHost` and `currencyAPI`. Check: `FXContractTests` passes.

## 17. F185 Registry check before value

- [x] 17.1 Add tests in `FXContractTests.swift`: rates `{"XYZ": null, "EUR": 0.9}`, `{"XAU": {"a":1}}` and a boolean for an unregistered code still return EUR; `"time_next_update_unix": null` and an NBG item `"date": null` are accepted; `"EUR": 0`, `"EUR": -1` and a 40-digit EUR value fail with `invalidResponse`. Red: the first four cases throw.
- [x] 17.2 Make `quote(base:code:value:nominal:)` take autoclosures and check the registry first; map null metadata to nil. Check: `FXContractTests` passes. Add the fail-closed sentence to `docs/currency-rate-integrations.md`.

## 18. F202 Date role of timestamp rows

- [x] 18.1 Add a test in `FXGoldenTests.swift`: rows from exchangeRateOpen, exchangeRatePaid latest, openExchangeRates, currencyAPI and exchangeRateHost have `publication.dateRole == .observation`. Red: `.effective`.
- [x] 18.2 Pass `dateRole: .observation` at the three call sites. Check: `FXGoldenTests` passes.

## 19. F686 NBG date prefix (uncertain)

- [x] 19.1 Add a test in `FXGoldenTests.swift` with `validFromDate: "2026-10-02T20:00:00.000Z"` and batch date `2026-10-03T00:00:00.000Z`: assert the observation date and the retained raw date text. If the documented rule and the test disagree, the issue reproduces; otherwise it does not.
- [x] 19.2 If it does not reproduce, add one sentence on the date rule to `docs/currency-rate-source-research.md` and make no code change. If it reproduces, fix `nbg()` to the documented rule and record the red. (not reproduced; docs sentence added)

## 20. F203 Frankfurter blend date (uncertain)

- [x] 20.1 Add a test in `FXGoldenTests.swift`: the blend row has `referenceDate` equal to the aggregate date, kind `blendedReference`, and every contributor date and excluded flag retained; a provider-variant read has kind `officialReference`.
- [x] 20.2 No code change unless the test contradicts `docs/currency-rate-integrations.md`. Record the Application-area hand-off (staleness from contributor dates) in evidence.md. (not reproduced; hand-off in evidence.md)

## 21. F200 TBC dated official reads (uncertain)

- [x] 21.1 Add a test in `FXContractTests.swift`: a dated `.tbcOfficial` read labels rows with the requested date, date role observation, and a raw-date text that says the date is not confirmed; a latest read uses the retrieval UTC day.
- [x] 21.2 No code change unless the test contradicts the docs. Add to `docs/currency-rate-integrations.md` that a dated TBC official row is the requested day and not a confirmed effective date, with the NBG route as the check. (not reproduced; docs sentence added)

## 22. F201 TBC nominal (uncertain)

- [x] 22.1 Add a test in `FXGoldenTests.swift`: a TBC official payload `{"currency":"RUB","value":0.03}` gives base RUB, quote GEL, value 0.03 and nominal 1.
- [x] 22.2 No code change. Add the sentence "verify per-unit quoting against live data before relying on currencies that NBG quotes per 100" to `docs/currency-rate-integrations.md`. (not reproduced; docs sentence added)

## 23. F169 Credential-store errors

- [x] 23.1 Add tests in `FXKeychainTests.swift` for the internal status mapping (`errSecInteractionNotAllowed`, `errSecAuthFailed`, `errSecDecode`, `errSecParam` give `credentialStoreUnavailable`; `errSecItemNotFound` gives nil or success) and a non-UTF-8 payload test through the internal decoder. Change `foreignCredentialErrorIsSanitized` in `FXFailureTests.swift` to expect `credentialStoreUnavailable`. Red: the case does not exist.
- [x] 23.2 Add `FXError.credentialStoreUnavailable` in `Sources/VeyrandiCore/Domain/Exchange/FXSource.swift`, one status-mapping function in `FXKeychainCredentials`, and use it in `credential`, `save` and `remove`; map foreign store errors in `FXRequests.credential()`. Check: `FXKeychainTests`, `FXFailureTests` and `FXServiceTests` pass.

## 24. F182 Data protection keychain

- [x] 24.1 Covered by the query assertion in task 10.2 (red until the flag exists). (covered by `productionQueryUsesTheDataProtectionKeychainOnThisDeviceOnly`)
- [x] 24.2 Add `kSecUseDataProtectionKeychain: true` to `identity()` with the internal `dataProtection` option. Check: `FXKeychainTests` passes. Update the Keychain paragraph in `docs/currency-rate-integrations.md`.

## 25. F737 Total table order

- [x] 25.1 Add tests in `FXContractTests.swift`: an NBG payload with two items of equal code, rate and date but different item `date` text gives the same table for both item orders, ordered by raw date; two Treasury unmapped entries with equal identifiers and different values keep value order. Run the test several times to record a red run (hash seeding is per process).
- [x] 25.2 Extend the `table()` comparator and the unmapped sort to the full key (design: Deterministic order). Check: `FXContractTests` passes in 10 repeated runs.

## 26. F209 Timestamp lower bound

- [x] 26.1 Add tests in `FXParsingTests.swift` and `FXContractTests.swift`: timestamp 0, 1 and 631151999 fail with `invalidResponse`; 631152000 is accepted. Red: 0 gives a 1970 table.
- [x] 26.2 Add the lower bound to `stamp()`. Check: the tests pass.

## 27. F192 Strict numeric and date text

- [x] 27.1 Add tests in `FXParsingTests.swift`: a non-CBR rate string "1,234" fails; CBR "80,5000" is exactly 80.5 and CBR "1,2,3" and "1,234,5" fail; "1-2e1", "--1e1", "1e+", "1e1e1" and "0x1p3" as timestamp fail; "1e2", "-1.5E-3" pass; a date text "2026-10-03Tgarbage" fails and "2026-10-03T00:00:00.000Z", "2026-10-03T10:00+04:00" pass. Red: all failing cases are accepted.
- [x] 27.2 Apply the stricter grammars (design: Provider text and dates). Check: `FXParsingTests` and the contract tests pass.

## 28. F181 Accept header

- [x] 28.1 Add a test in `FXRequestShapeTests.swift`: `Accept` is `application/xml` for CBR and ECB, `text/csv` for Federal Reserve and `application/json` for every other source. Red: always JSON.
- [x] 28.2 Choose `Accept` by source format. Check: `FXRequestShapeTests` passes.

## 29. F186 Date parameter per source

- [x] 29.1 Add tests in `FXRequestShapeTests.swift`: dated Treasury, Federal Reserve, ECB, ExchangeRate-API and Open Exchange Rates requests hold no `date` item; dated NBG, Frankfurter, currencyAPI, exchangeRateHost and TBC official requests hold `date=YYYY-MM-DD`; dated CBR holds `date_req=DD/MM/YYYY`. Red: Treasury, Federal Reserve and ECB hold `date`.
- [x] 29.2 Make the date parameter optional per source. Check: `FXRequestShapeTests` passes.

## 30. F173 Currencies hint

- [x] 30.1 Add a test in `FXRequestShapeTests.swift`: a query with `currencies: ["USD","EUR"]` and one with none give the same URL for every source (the field is not forwarded). This passes today; it pins the documented contract, so no red is expected.
- [x] 30.2 Document `FXQuery.currencies` as a coverage hint in `docs/currency-rate-integrations.md` and record the cache-key hand-off in evidence.md.

## 31. F180 Credential encoding

- [x] 31.1 Add a test in `FXRequestShapeTests.swift`: an exchangerate.host key `a+b&c=d%e#f` appears in `URL.query` as `access_key=a%2Bb%26c%3Dd%25e%23f` and reads back unchanged through `queryItems`. Red: `+` stays raw.
- [x] 31.2 Build query items as percent-encoded with the unreserved set. Check: `FXRequestShapeTests` and the Treasury pagination test pass.

## 32. F187 Federal Reserve format (uncertain)

- [x] 32.1 Add tests in `FXRangeTests.swift` and `FXGoldenTests.swift`: a request-shape test for ISO `from`/`to`, and a parse test whose fixture has the live header cell `"Unique Identifier: "` with the trailing space and quoted cells. Red: the parser throws `invalidResponse` because it compares to `Unique Identifier:`.
- [x] 32.2 Trim the first cell text in the Federal Reserve parser. ISO dates stay because the endpoint accepted them on 2026-10-07. Record the live check date and the trailing-space finding in `docs/currency-rate-source-research.md`.

## 33. F190 Treasury page order and completeness

- [x] 33.1 Add tests in `FXTreasuryTests.swift`: page requests carry `sort=-record_date,country_currency_desc`; pages that hold 3 rows with `total-count` 4 fail with `invalidResponse`; a response without `total-count` fails; a matching count succeeds. Update `FXTreasuryPaginationTests` and the other Treasury fixtures with `total-count`. Red: the sort key is `-record_date` and mismatches are accepted.
- [x] 33.2 Change the sort and verify the count in `treasurySnapshot`. Check: `FXTreasuryTests` and `FXTreasuryPaginationTests` pass.

## 34. F171 Turkey-Lira mapping

- [x] 34.1 Add tests in `FXTreasuryTests.swift`: "Turkey-Lira" 1420000.0 dated 2003-12-31 is unmapped with its value and date; 2.6 dated 2026-09-30 maps to TRY; 2014-12-31 is unmapped and 2015-01-01 maps; a caller mapping `["Turkey-Lira": "TRY"]` applies to 2003-12-31. Red: the 2003 row becomes TRY 1420000.
- [x] 34.2 Replace the default mapping dictionary with `(identifier, code, since)` entries; only "Turkey-Lira" has a bound. Check: `FXTreasuryTests` passes. Update the Treasury paragraph and the label history in the docs.

## 35. F207 Unmapped row with a bad rate

- [x] 35.1 Add tests in `FXTreasuryTests.swift`: a snapshot with "Euro Zone-Euro" 0.9 and "Zimbabwe-Dollar" "0.0" returns the EUR observation and an unmapped Zimbabwe entry with nil value; the same with "bad" and a missing `exchange_rate` field; a mapped row with "0" or "bad" still throws `invalidResponse` (existing `treasuryInvalidDecimalIsTyped` stays). Red: the first case throws.
- [x] 35.2 Look up the mapping before parsing the rate (design: Treasury mapping and snapshot checks). Check: `FXTreasuryTests` and `FXFailureTests` pass.

## 36. F183 Treasury discovery size

- [x] 36.1 Add a test in `FXTreasuryTests.swift`: the discovery request has `page[size]=1` and the following page requests have `page[size]=1000`. Red: discovery asks for 1000.
- [x] 36.2 Set the discovery page size to 1. Check: `FXTreasuryTests` passes.

## 37. F198 Parser and numeric gaps

- [x] 37.1 Add the remaining unit tests that no other group covers: `FXJSONParser` (depth 17 and 100,001 nodes fail with `resourceLimit`, trailing text, invalid escapes, `\u0000`-style strings, leading zeros, duplicate keys), `FXXMLRates` (entity markers in UTF-16, size cap), `FXCSV` (unterminated quote), `FXDateText` and `FXNumeric` corners not in group 27, in `FXParsingTests.swift`. Groups 1, 10, 13, 15 and 27 close the other listed gaps; record which tests close which gap.

## 38. F184 Provider semantics tests

- [x] 38.1 Add `FXGoldenTests.swift` with one golden test per source for the existing fixtures: exact base, quote, value, nominal, referenceDate, kind and provider for every row (CBR 80,00 with nominal and 100-nominal RUB, NBG rate and quantity with RUB 100, ECB EUR base, Frankfurter blend with contributors, exchangeRateHost USDEUR, Treasury reporting kind, TBC buy and sell). Add one historical fixture per dated route.

## 39. F785 Fixture direction and per-source assertions

- [x] 39.1 Replace the Federal Reserve fixture in `FXProviderTests.swift` with the live-shaped sample (design: Fixtures): add golden assertions for one `RXI$US` series (1 EUR = 1.1367 USD, base EUR) and one `RXI` series (1 USD = 1.4169 CAD, base USD). Fix the header text that said "Euro per US dollar". Red for the old fixture: assert the header and identifier agree; the old pair did not.

## 40. Docs and final gates

- [x] 40.1 Update `docs/currency-rate-integrations.md`: ranges and budget text (one request per span, Treasury and Federal Reserve windows, future-day cap, discovery cost), next-day publication, error mapping and `credentialStoreUnavailable`, Accept and date parameters, `FXQuery.currencies` hint, redaction, size limits and redirect behavior, TBC notes. TDD is not applicable to docs; the check is a link and text review plus `git diff --check`.
- [x] 40.2 Run the full suite: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`. Record the result in evidence.md.
- [x] 40.3 Run `xcrun swift-format format -i` on changed Swift files, then `./tools/lint.sh`. Record the result.
- [x] 40.4 Run `./tools/openspec.sh validate fix-review-fx-integrations --strict --no-interactive`. Record the result.
