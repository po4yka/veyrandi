# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F179 | FXParsingTests.csvOverTheSharedLimitIsTooLarge, xmlOfAnotherSourceUsesTheStandardLimit, clientRejectsResponsesOverTheSourceLimit | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXParsingTests` | CSV oversize threw `invalidResponse` and CBR XML oversize threw `invalidResponse` instead of `responseTooLarge` | all 7 tests pass; `rg 4_000_000\|32_000_000 Sources` shows the definition and the `FXTransportLimits` default only |
| F177 | FXParsingTests.csvFieldLimitIsEnforcedInLinearTime, csvParsesQuotesNewlinesAndRowEndings, csvAllowsAFieldAtTheLimit | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXParsingTests` | 200,000 non-ASCII characters took 35.5 s (bound 2 s); a 100,000-byte ASCII field took 12.4 s | 0.016 s and 0.023 s; quote, newline and row-ending test unchanged and green |
| F204 | FXContractTests.keylessHTTPFailures, keyedHTTPFailures | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXContractTests` | NBG with 401 and 403 threw `unauthorized`, expected `http(401)` and `http(403)` | 17 tests pass; keyed currencyAPI still returns `unauthorized` |
| F205 | FXRequestShapeTests.keyedRequestPrintsOnlyTheHost (4 keyed sources) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXRequestShapeTests` | 9 issues: `dump` and `String(reflecting:)` printed the token, full URL and key query | passes; all forms print only the host |
