# Proposal

## Why

A code review of the FX provider integrations (HTTP transport, CSV, JSON and XML parsing, normalization, Treasury and Keychain credentials) produced 39 findings: 34 confirmed and 5 uncertain. The most serious findings show that a Treasury range read cannot succeed for ranges over 16 days, that ExchangeRate-API history responses cannot be parsed, that a dated Treasury read can return a rate about one million times too large for TRY, and that Federal Reserve dated reads return nothing on weekends. Other findings show credential-store failures reported as bad keys, a next-day publication that hides today's rate, weak numeric and date text validation, a nondeterministic table order, and almost no tests for the real transport, the Keychain store and per-source normalization.

## What Changes

- Read Federal Reserve and Treasury ranges with one windowed query instead of one query per day. Read a Federal Reserve date with a 10-day window and keep the latest observation at or before the date. Do not request calendar days after the next UTC day. Filter unmapped Treasury evidence by the requested period. (F165, F188, F196, F175, F183)
- Keep the rate in force when a next-day publisher (NBG, CBR) answers a latest read with a table dated after today. (F199)
- Make Treasury currency mapping date-aware for the reused "Turkey-Lira" label, keep unmapped rows with a bad rate as evidence instead of failing the snapshot, sort pages with a tiebreak, and verify the row count against the API total. (F171, F207, F190)
- Parse the ExchangeRate-API history response from its year, month and day fields. Reject dated responses stamped after the requested day. Check the currency registry before reading a rate value and treat null optional metadata as absent. Label timestamp-derived rows as observation dates. (F166, F168, F185, F202)
- Map documented in-body provider errors to typed failures (F172). Report 401 and 403 from keyless sources as HTTP failures (F204). **BREAKING**: add `FXError.credentialStoreUnavailable` in `VeyrandiCore` for Keychain and credential-store failures, so `unauthorized` means only that a provider rejected a key. (F169)
- Harden numeric, timestamp and date text parsing: decimal comma only for CBR, anchored exponent grammar, decimal-only timestamps with a lower bound, validated ISO time suffix. (F192, F209)
- Send a source-specific `Accept` header and the `date` parameter only to sources that define it. Percent-encode credentials in query strings with the unreserved set. Document `FXQuery.currencies` as a coverage hint. (F181, F186, F180, F173)
- Redact `FXHTTPRequest` in reflection and debug output. Add `kSecUseDataProtectionKeychain` to Keychain queries. Invalidate the URL session when the transport is released. Read response bodies in chunks through one task delegate that refuses redirects and enforces the byte cap. Define response size limits in one place. Parse CSV over UTF-8 bytes with integer counters. Make table and unmapped ordering a total order. (F205, F182, F206, F178, F179, F177, F737)
- Add the missing tests: real transport, Keychain, request shape, error bodies, parsers, numeric text and per-source golden values; correct the Federal Reserve fixture. (F790, F789, F198, F184, F785)
- Resolve the uncertain findings with tests first: NBG date prefix, Frankfurter blend dates, TBC dated reads and TBC nominal quantity. The tests pin the documented behavior and the code changes only if a test shows a defect. (F686, F203, F200, F201, F187)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `currency-rate-sources`: ADDED requirements for windowed dated and range reads, next-day publication, date-aware Treasury evidence, typed provider and credential-store errors, strict numeric and date text, request hygiene and redaction, bounded chunked response reading and deterministic table order.

## Impact

Sources in `Sources/VeyrandiIntegrations/Exchange/` and tests in `Tests/VeyrandiIntegrationsTests/Exchange/`. One small addition outside the owned area: the `credentialStoreUnavailable` case of `FXError` in `Sources/VeyrandiCore/Domain/Exchange/FXSource.swift` (no exhaustive switch over `FXError` exists). Docs: `docs/currency-rate-integrations.md` and `docs/currency-rate-source-research.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the changed `FXError` contract and the changed Treasury and Federal Reserve request shapes update every call site directly.

Not changed here: the `FXRateService` cache overwrite that follows an empty eligible table, and the `FXQuery.currencies` cache key. Both belong to the Application area. The design names the Integrations-side mitigation for the first and the hand-off for both.
