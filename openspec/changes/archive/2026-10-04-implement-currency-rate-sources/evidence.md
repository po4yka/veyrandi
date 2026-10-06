> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Implementation evidence

Date: 2026-10-04. Baseline: `1942b54fc5cb927b980ed6cf3d347dbf241a6d7b`
on `main`. Other contributors' skills, design documents, mockups and agent state
were excluded from the intended patch and isolated review snapshot.

## Scope and contracts

Implemented twelve routes in Core, Application and Integrations. The source
registry, fixed HTTPS requests, exact observations, query service, memory cache,
Keychain interface and native transport are public APIs for future UI composition.
No screen, ledger mutation, production dependency, migration, provider enrolment,
paid purchase, publisher secret or sync capability was added.

[Usage and limitations](../../../../docs/currency-rate-integrations.md) describe
capabilities, date meanings, retention, direct recipients, activation and keys.
[Research](../../../../docs/currency-rate-source-research.md) records primary sources.
Additional schema checks used the official Federal Reserve H.10 data download,
Treasury Fiscal Data JSON, TBC SDK response records and the TBC
[official dated route](https://developers.tbcbank.ge/reference/exchangerates-get-official-rates-api).
TBC commercial and official routes have separate history capabilities.

## TDD observations

All red observations below were runtime failures after the relevant public API
compiled. Compiler, lint and fixture preparation failures were not counted as red.
Logs are local evidence under `.local-output/`; they are not release artifacts.

| Command | Observed red | Implemented rule and green evidence |
| --- | --- | --- |
| `swift test --filter nominalCrossRate` | `fx-red-model.log`: `.unavailable`, one failure | Exact nominal pivot yields USD/RUB = 250/3; `fx-green-model-refactor.log` passed |
| `swift test --filter allSourceReads` | `fx-red-providers.log`: all twelve cases returned `.unavailable` | All twelve concrete adapters normalize synthetic contracts; `fx-green-providers.log` passed |
| `swift test --filter offlineCachePreservesDate` | `fx-red-service.log`: `.unavailable` | Cache fallback preserves dates, missing codes, stale state and failure; `fx-green-service.log` passed |
| `swift test --filter FXServiceTests` | `fx-red-freshness.log`: stale EUR hidden by fresh USD | Age checked per requested currency; final check passed |
| `swift test --filter FXContractTests` | `fx-contract-tests.log`: XML entity declaration returned success | DTD/entity declarations rejected before parsing; final check passed |
| `swift test --filter FXTreasuryPaginationTests` | `fx-red-pagination.log`: GEL missing, one request, no exact-quarter filter | Discover quarter then read every bounded page for that quarter; final check passed |
| `swift test --filter bankCrossUsesBuyThenSellAndIdentityIsOne` | `fx-red-bank-identity.log`: identity multiplier differed from one | Same-currency bank conversion is one; final check passed |
| `swift test --filter tableRejectsConflictingPublishedQuote` | `fx-red-conflicts.log`: conflicting values accepted | Conflicting normalized provider/pair/date/kind values fail; final check passed |
| `swift test --filter absentProviderErrorAllowsRates` | `fx-red-error-flag.log`: `error:false` and `error:null` rejected | Only actual error payloads fail; final check passed |
| `swift test --filter tbcUnexpectedPivotFails` | `fx-red-tbc-pivot.log`: non-GEL pivot accepted as GEL | Unexpected declared commercial pivot rejected; final check passed |
| `swift test --filter FXFailureTests` | `fx-red-foreign-errors.log`: three foreign or decimal errors escaped | Direct adapter maps transport, credential and Treasury parse errors to safe `FXError`; final check passed |
| `swift test --filter tbcOfficialHistoricalRead` | `fx-red-tbc-history.log`: `.unsupported` | Official dated endpoint and request-day observation provenance; final check passed |

The complete Swift test gate initially exposed two pre-existing clock-dependent
fixtures (`recordAndReadIdentityCannotBeSubstituted` and
`resolvedSnapshotIntegrity`). Their removal date could precede the default
creation date. Both fixtures now use the same explicit source record date for
creation and removal. No production lifecycle rule changed. The final full
check covers these existing assertions.

Additional regressions cover inverse and identity conversion, provider/date
coherence, future cutoff, explicit Core quantization, retained exact derivation,
bank buy/sell paths, exact 28-digit JSON tokens and exponents, duplicate keys,
malformed responses for all twelve routes, no credential and unsupported history
before network access, HTTP auth/quota/status failures, oversized responses,
range budget preflight, cancellation at the fetch boundary, source disablement
before cache access, unknown Treasury values and API request redaction.

Documentation and project graph updates need structural checks rather than a
behavioral red test. The usage example was compiled in a local scratch executable:
`swift build --package-path .local-output/fx-live-smoke` passed.

## Scenario coverage

- Complete registry: `allSourceReads`, `reviewedHostsAndNoAmounts` and capabilities.
- Unsupported history: `unsupportedHistoryDoesNotRequest`; TBC official history
  has its own positive contract test.
- Nominal normalization: `nominalCrossRate` and exact evidence legs.
- Prior/future dates: Core cutoff tests, cache date tests and live source dates.
- Credentials/quotas: missing-key preflight, safe HTTP statuses and absent-error
  payload regressions. Keys are synthetic in tests and never enter `FXTable`.
- Size/cancellation: `oversizedResponseFails`, `boundedRangeDoesNotRequest`,
  `cancelledTaskDoesNotRequest`, byte streaming bounds and entity rejection.
- Offline/source selection: `offlineCachePreservesDate`, per-currency age checks
  and `disabledSourceCannotUseCachedEvidence`.
- Accepted basis: explicit quantization retains exact derivation; no ledger API
  is called by any rate acquisition path.

## Repository gates

- `xcodegen generate`: passed. Generated project adds both test bundles and the
  aggregate scheme; the focused unit lane selects both new bundles.
- `./tools/openspec.sh validate implement-currency-rate-sources --strict`: passed
  before production behavior and after the final capability update.
- `./tools/check.sh`: passed, final log `fx-check-final4.log`. Tool tests,
  specification checks, graph/skill/privacy checks, strict formatting/lint and
  Swift tests with warnings as errors passed. Swift Testing reported 468 Core,
  21 Integrations, 4 Application and 1 typography tests (parameterized cases
  are included in their test declarations).
- `./tools/analyze.sh`: passed, log `fx-analyze-final3.log`, fresh unsigned test
  build and semantic coverage of all 405 first-party Swift files; zero violations.
- `./tools/build.sh`: passed after the final TBC change, `fx-build-final3.log`.
- `xcrun simctl list devices available`: confirmed dedicated Veyrandi iOS 27 Validation
  Simulator `01E29249-CC31-49C5-B1E2-FDE826581239`.
- `VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh`:
  passed after the final change, `fx-ios-closeout.log`, result bundle
  `.local-output/tests-all-20261004T141349Z-82699.xcresult`.
  Core, typography, Application and Integrations rules, UI launch, e2e launch
  and six screenshot comparisons passed. No recording or baseline acceptance.

## Independent scoped review

Used `autoreview` on a separate local clone with only intended files copied.
The final command was:

```sh
~/.codex/skills/autoreview/scripts/autoreview --mode local \
  --output ~/GitHub/veyrandi/.local-output/fx-autoreview-closeout.md \
  --json-output ~/GitHub/veyrandi/.local-output/fx-autoreview-closeout.json
```

Working directory: `.local-output/fx-review/veyrandi`.
TruffleHog passed. Structured review returned no findings and exit zero, at the
skill's default P0 threshold. No finding was accepted or rejected. This is a
blocking-defect review, not proof that all lower-priority concerns are absent.
The parent checked source contracts, final ownership, module dependencies,
privacy, generated graph and boundary regressions separately.

## Live public observations

`swift run --package-path .local-output/fx-live-smoke Smoke` used the concrete
native URLSession transport and normal HTTPS. Final successful log:
`fx-live-smoke-second.log`. No key or financial amount was sent.

| Source | Quote rows | Source reference dates | Priority coverage |
| --- | --- | --- | --- |
| NBG | 42 | 2026-10-03 | USD/EUR/RUB/GEL |
| CBR | 53 | 2026-10-03 | USD/EUR/RUB/GEL |
| ECB | 29 | 2026-10-02 | USD/EUR |
| Frankfurter | 155 | 2026-10-02 and 2026-10-04 | USD/EUR/RUB/GEL |
| ExchangeRate-API Open | 157 | 2026-10-04 | USD/EUR/RUB/GEL |
| Federal Reserve | 230 | 2026-09-14 through 2026-09-25 | USD/EUR |
| Treasury | 12 mapped, 162 unmapped | 2026-06-30 | USD/EUR/RUB/GEL |

The first ECB attempt returned a safe transport error; a subsequent normal native
request succeeded. No TLS exception was used. Counts describe observed public
responses, not a freshness guarantee. Federal Reserve and Treasury are not live
market quotes. Unknown Treasury identifiers remain exact unmapped evidence.

## Material acceptance limits

No live key was available for ExchangeRate-API paid, Open Exchange Rates,
currencyapi, exchangerate.host or TBC. Tests use reviewed schemas and synthetic
credentials. TBC official responses lack inline effective date and nominal fields;
the adapter interprets `value` as GEL per currency unit and labels its reference
day as observation. Confirm this unit contract with a live provider account before
using TBC official values as an authoritative basis; direct NBG retains explicit
nominals. Keychain CRUD, country-specific connectivity, quota/plan entitlement,
source data rights and app-funded native access have no live acceptance evidence.
Sources require explicit activation; the UI and a durable cache remain separate
work. Unsigned checks do not establish signing, store readiness or paid access.

Git publication follows this archive. The final user handoff records its actual
commit and remote verification; no published SHA is claimed in this file.
