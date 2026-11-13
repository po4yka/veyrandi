# Tasks

Status: future implementation backlog. All tasks remain unimplemented. This
planning request does not authorize apply or real-source access. Record actual
red/green commands, test names and outcomes in evidence for each selected slice.

## 1. Select the first bounded host slice

- [ ] 1.1 Record the selected synthetic host slice, exact scenario IDs, public service boundaries and module placement; verify the slice map covers registry, normalization and access limits without requiring personal accounts or a backend.
- [ ] 1.2 Identify required F-005/F-007/F-022/F-024 financial account/import/persistence contracts before end-to-end ingestion; deliver bounded prerequisite specifications and verify no connector can claim a ledger save before these owners exist.

## 2. Registry and truthful capabilities

- [ ] 2.1 Write public registry/eligibility tests for duplicate IDs, missing declarations, unsupported datasets, disabled adapters and absent backend prerequisites; run the tests and record the expected behavioral red result.
- [ ] 2.2 Implement minimal manifest validation and explicit bundled registration with a synthetic test adapter; run the same tests green and verify no executable remote loading.
- [ ] 2.3 Document the actual manifest and registration API plus evidence level; verify every required field and supported operation matches the tested current contract.

## 3. Exact normalized evidence

- [ ] 3.1 Write normalization boundary tests for exact decimal amount/unit/sign, source/account identity, date-only values, balance basis, invalid precision and unknown fields; observe expected red without a provider request.
- [ ] 3.2 Implement the smallest normalized values and validation through the current core boundary; verify those tests green and source/user values remain separate.
- [ ] 3.3 Document typed evidence and unsupported-state semantics; verify independent worked examples match expected money, timestamps and coverage.

## 4. Protected access and transport

- [ ] 4.1 Write access/transport tests for callback mismatch/cancellation, revoked scope, known excessive key permissions, uninspectable key scope, unexpected origins/redirects and secret redaction; observe expected red through public services.
- [ ] 4.2 Implement scoped credential handles, Keychain access, declared browser-code/PKCE flow, approved origins and connection-generation checks; verify the tests green without using real account credentials.
- [ ] 4.3 Write then pass tests for rotating refresh credentials and per-key request ordering under concurrent reads; document source-specific coordination and multi-device key restrictions where required.
- [ ] 4.4 Document actual scopes, credential accessibility, source/intermediary recipients and retention; verify privacy manifest/usage-description needs against implemented APIs, then run the applicable gate.

## 5. Account binding and review prerequisites

- [ ] 5.1 After the bounded account/import prerequisites exist, write account-binding tests for selected book/account/range, unselected source data, renamed accounts and uncertain reconnect identity; observe expected red.
- [ ] 5.2 Implement discovery and reviewed binding through existing account owners; verify the same tests green and no name-based destination substitution.
- [ ] 5.3 Write UI/e2e tests for scope disclosure, authorization cancellation, account mapping and denied access, then implement the smallest flow; verify tests green and inspect loading/empty/error/accessibility layouts with synthetic data.

## 6. Durable page ingestion

- [ ] 6.1 Write sync-coordinator tests for repeated pages, malformed items, failed staging/checkpoint persistence, cancellation, cursor expiry, rate limits and connection stop; observe expected red through the public staged-import boundary.
- [ ] 6.2 Implement bounded paging, durable page/checkpoint transitions, source-aware retry and current generation checks; verify tests green and no unpersisted page is skipped.
- [ ] 6.3 Write then pass tests for atomic multi-page batches and provider-declared cursor restart semantics; document page progress versus final batch checkpoint and verify partial batches cannot claim complete coverage.
- [ ] 6.4 Document backfill/lookback/coverage and manual versus best-effort background refresh; run applicable unit and app gates for changed scheduling behavior.

## 7. Corrections and reconciliation

- [ ] 7.1 Write import-review tests for pending replacement across pages, source revisions, user corrections, equal purchases, manual/Shortcuts/file overlap, and absence from partial data; observe expected red through the existing import owner.
- [ ] 7.2 Implement minimal identity/revision matching and reviewed uncertain linkage; verify tests green without duplicate effects or unexplained deletion.
- [ ] 7.3 Write then pass UI/e2e recovery tests for partial import, conflicting corrections and reconnect; document expected retained history and coverage, and inspect affected error/empty states.

## 8. Exchange evidence

- [ ] 8.1 After current trade/cash owners exist, write dataset tests for exact quantities, ambiguous tickers, network asset identity, base/quote/fee legs, deposits/withdrawals, internal transfers, unsupported instruments and missing prices; observe expected red.
- [ ] 8.2 Implement normalized exchange datasets and reviewed links through those owners; verify tests green, one intended financial effect, and explicit unvalued/unsupported results.
- [ ] 8.3 Document supported datasets and source fee/confirmation semantics; verify synthetic trade and transfer examples and run relevant unit/UI checks.

## 9. Stop, revocation and health

- [ ] 9.1 Write lifecycle tests for pause, unlink, credential removal, late response rejection, unsupported/failed remote revocation, disabled adapter and separate deletion; observe expected red.
- [ ] 9.2 Implement lifecycle state and generation invalidation with truthful remote outcomes; verify the same tests green and accepted records remain available.
- [ ] 9.3 Write then pass UI/e2e tests for stale/partial/failed health, reconnect and disconnect; inspect screenshot states and document actual retention and provider-side recovery.

## 10. Independent adapter contribution

- [ ] 10.1 Deliver the shared conformance suite and contributor instructions against the implemented host; verify fixtures contain only synthetic data and each declared failure/capability has a public assertion.
- [ ] 10.2 Before a real bank/source adapter, record official API contract, public access/rights, region, read scopes, history, terms, costs and backend status; verify no unresolved prerequisite is shown as eligible.
- [ ] 10.3 Add that adapter test-first, observing red normalization/contract cases before minimal green implementation; verify source-specific changes are limited to adapter, manifest, tests, registry and build wiring.
- [ ] 10.4 Add an independent second source, preferably an exchange with eligible read access, through the same red/green contributor path; verify no provider branch enters ledger rules or generic sync.
- [ ] 10.5 Where separately authorized source test access exists, execute bounded service/device acceptance and record actual capabilities and gaps; otherwise explicitly record why real-source acceptance remains unverified.

## 11. Final implementation integration

- [ ] 11.1 Map all 35 spec scenarios to observed tests or justified manual checks and verify F-240–F-252 plus J-150–J-161 coverage without implementation placeholders or skipped acceptance.
- [ ] 11.3 Inspect the final implementation diff for source rights, credentials, diagnostics, privacy and scope; mark tasks only after observed checks and archive only after actual implementation completion.

## Final check

Owner decision (2026-11-13): the check task 11.2 is replaced by the one final check below. The checks that `evidence.md` already records stay valid.

- [ ] Final check: run lint, the package or tool tests that cover this change, and only the affected UI test classes on one dedicated Simulator; record the commands and results in `evidence.md`.
