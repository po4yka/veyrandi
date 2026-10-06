> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Manual operation conversion evidence

Date: 2026-10-04. Branch: main. Scope: manual rate entry at the shared API boundary, operation preview, and accepted ledger effects. Existing design and skill edits were excluded.

## Specification and TDD

The proposal, design, tasks, and ledger delta were written before production behavior. `./tools/openspec.sh validate add-manual-operation-conversion --strict` passed before implementation. Apply context was read. TDD applies to both new public APIs and changed ledger acceptance. Documentation and generated references reuse those runtime tests and repository checks.

| Slice | Red command and observed result | Green command and observed result |
| --- | --- | --- |
| Manual basis | `swift test --filter ManualExchangeRateTests`: `manualEvidence` threw missingReference("manual conversion") with a compiling factory. | Same command passed after the factory recorded the manual rate and provenance. |
| Offline conversion | `swift test --filter OperationConversionTests`: `manualConversion` threw missingReference("operation conversion") with a compiling API. | Same command passed after validation and exact conversion were added. |
| Accepted exact conversion | `swift test --filter ManualConversionLedgerTests`: `exactAcceptance` threw invalidValue("component movement amount") with the existing Decimal product path. | `swift test --filter 'ManualExchangeRateTests|ManualConversionLedgerTests|OperationConversionTests'` passed after ledger acceptance used MoneyCalculations.converted. |

The ledger regression uses EUR 10000000000000000000000000000000000.02 and a manual rate of 1.0000000000000000000000000000000000005. The exact product is just above a half-cent tie. The specified half-even result is USD 10000000000000000000000000000000000.03. The old intermediate Decimal path rejected this movement. This is a rounding regression, not a product amount cap.

## Scenario coverage

- `manualEvidence`: exact decimal, direction, explicit future financial date, manual source, and optional observation time.
- `supportedPairs`: all 56 directed distinct pairs among USD, EUR, RUB, GEL, CAD, JPY, KWD, and CHF, including currencies outside priority provider coverage. The factory uses the general Currency validation, with no pair allowlist.
- `invalidRate` and `invalidEvidence`: zero, negative, malformed, exponent, nonfinite and unrepresentable text, identity code with different precision, and nonfinite observation time.
- `manualConversion`, `destinationRounding`, `invalidAmounts`, and `independentEvidence`: offline preview, signed movements, half-even destination rounding at zero and three minor units, zero and invalid-precision input, rounded zero, mismatched source currency, and unchanged provider evidence.
- `exactAcceptance`: accepted movement agrees with exact conversion despite intermediate Decimal rounding loss.
- `convertedComponents`: foreign income, expense, and refund, with a future actual date.
- `correctionAndReplay`: manual transfer replacement changes USD 90 to USD 110 while EUR remains zero, retains original basis, advances the revision once, reconstructs the book, and replays without duplicate effects. Principal adds no spending.

## Observed checks

- `xcodegen generate`: regenerated the project; only three test file references were added; the two new production files use the existing Swift package graph.
- `./tools/check.sh`: first failed on two test formatting rules. After the formatting fix, `./tools/check.sh` passed: 25 tooling tests, strict specs, graph, skills, privacy manifest, lint/format, and 505 host Swift test functions (475 Core, 8 Application, 21 Integrations, 1 typography), with warnings as errors.
- `./tools/analyze.sh`: fresh unsigned test build and semantic analysis passed. Compiler evidence covered all 410 first-party Swift files; zero violations. Logs: `.local-output/static-analysis.uJ2c1O/`.
- `./tools/build.sh`: unsigned Simulator build passed.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh`: all layers passed on the dedicated Veyrandi iOS 27 Validation Simulator (iPhone 17, iOS 27.0 build 24A434): 513 test functions, zero failed or skipped tests, including all six snapshot comparisons. Result: `.local-output/tests-all-20261004T144316Z-16438.xcresult`.
- Structured autoreview: exit 0, no findings at the default P0 threshold. Review used an isolated clone with only intended files. TruffleHog passed. This is advisory source evidence; runtime tests above prove the changed boundary.

## Specification closeout

The ledger delta was appended under the existing main specification Requirements section. The existing title, purpose, and requirements were preserved. Strict ledger specification validation and `./tools/check-specs.sh` passed after sync. All task evidence was checked before archive. `./tools/openspec.sh archive add-manual-operation-conversion --skip-specs --yes` then archived the completed change. The main specification was already synchronized. `./tools/check-specs.sh` passed after archive: 25 active/spec items and 11 archived changes.

## Limits and handoff

The implementation is a shared model and API for later UI integration. No operation form, localized parser, new network request, persistence adapter, or external credential was added. Decimal text is strict; the UI must normalize localized input and show pair direction, rounded amount, and manual provenance. All existing exact-value representation errors remain explicit. No migration or compatibility path was added.

See [currency rate integrations](../../../../docs/currency-rate-integrations.md) for API usage. The authorized commit and push follow completed local gates; remote equality is verified separately after push.
