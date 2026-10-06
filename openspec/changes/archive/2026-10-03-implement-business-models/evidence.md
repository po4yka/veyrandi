> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Implementation evidence

Scope: all documented Core business model families, typed values and pure local
invariant checks. The existing app shell is unchanged. No storage, serialization,
command executor, provider client, crypto protocol, cloud entitlement or production
dependency was added. The pre-release data policy remains in force.

## Specification and model coverage

The parent created and strictly validated proposal, design, tasks and five
capability deltas before production code. Public constructors, aggregate validators
and pure calculations are the approved test boundary. The inventory at
[docs/business-models.md](../../../../docs/business-models.md) maps all public types to
source files. Every literal record name in docs/data-model.md has a public type;
links and small embedded values do not imply separate database tables.

There are 65 Domain source files, 127 DomainEntity record types and 364 public
record/value/policy types. Values use checked exact decimals and typed references;
records are immutable and Sendable. No Codable, migration or compatibility layer
was added. The product feature and journey statuses remain Planned.

## Parent TDD cycles

During parallel model construction, an ignored selected Swift package at
.local-output/exact-value-contract used symlinks to actual production primitive
files and actual tests. It used no copied implementation, stub or fixture-only
model. This permitted true assertion red/green before transitive model types were
complete. Whole-module compile failures are not behavioral red evidence.

Common selected command: swift test --package-path
.local-output/exact-value-contract --filter <suite-or-test>.
Logs below are under .local-output/business-models/.

| Public test | Observed assertion red | Minimal change and observed green | Logs |
| --- | --- | --- | --- |
| ExactDecimalTests.rejectsPartialParse | Foundation parsing accepted 12garbage | Strict plain decimal grammar and exact canonical round trip; test passed | decimal-red.log, decimal-green.log |
| ExactDecimalTests.roundsHalfEven | Plain rounding gave 1.01/-1.01 for 1.005/-1.005 | Explicit half-even rounding; three cases passed | rounding-red.log, rounding-green.log |
| MoneyAllocationTests | Three independently rounded equal shares totaled 9.99 instead of 10 | Largest remainder with stable UUID ties; exact 3.34/3.33/3.33 passed | allocation-red.log, allocation-green.log |
| FinancialDateTests.rejectsImpossibleDay | February 30 was accepted | Proleptic Gregorian validation and checked day arithmetic; test passed | date-red.log, date-green.log |
| ExactDecimalTests.rejectsRepeatingDivision | Foundation division silently returned a repeating approximation for 10/3 | Require exact reverse multiplication; test passed, six repeating cases also passed | division-red.log, division-green.log, primitives-regression.log |
| DateRolesTests.rejectsInvalidRecordedAt | Nonfinite recording instant was accepted | Require finite instant; test passed | date-roles-red.log, date-roles-green.log |
| CurrencyTests.fiatDenominations | BTC and an unknown ISO code were accepted | Foundation ISO currency inventory with non-fiat exclusions; test passed including JPY and historical DEM | currency-red.log, currency-green.log |
| RecordMetadataTests.rejectsImpossibleRemoval | Removal before creation was accepted | Require finite removal not before creation; test passed | metadata-red.log, metadata-green.log |

The strict-parser first command used swift test --scratch-path
.local-output/primitives-swift --filter ExactDecimalTests and reached the actual
assertion failure. Initial metadata/test helper attempts had concurrent compile
errors; the recorded red above was the rerun after compilation succeeded.

Additional public regression coverage passed: exact 0.10+0.20=0.30, mixed-currency
rejection, entry precision, overflow/repeating division, exact terminating 1/8,
strict malformed input, leap years 1900/2000, pre-1582 Gregorian days, year limits,
Int overflow, device-zone defaults, fractional seconds, invalid zones, typed
pointer kind/scope, revision overflow and opening/cutoff examples.

## Worker evidence and independent review

- [Ledger evidence](ledger-evidence.md) records observed movement, scope, split,
  conversion, balance, import, replay, refund, provenance and trash checks.
- [Planning, capital and life evidence](planning-capital-life-evidence.md) records
  coverage, funding, ownership, shifts, partitions, variants and lifecycle checks.
- [Integration evidence](integration-evidence.md) records current grants/recipients,
  consent, source cursor, typed restore and resolved context checks.

Read-only independent worker review found protected reassignment, indirect cost
cycles, unresolved context disclosure and excluded restore selection gaps. Each
was fixed in its owned family with observed red/green before final validation.
The parent also checked durable reconciliation/refund identity, aggregate refund
caps and grouped event lifecycle. Resolved context disclosure of additional fields
must be supplied by a trusted application caller; string content is not classified
by the models. This is a local contract, not a network or crypto guarantee.

## Capability scenario mapping

| Capability scenario | Observed test or inventory boundary |
| --- | --- |
| Exact values and finite limits | TypedIdentityTests.exactMoney, ExactDecimalTests.checkedArithmetic |
| Conversion and allocation | ExactDecimalTests.roundsHalfEven, MoneyAllocationTests |
| Invalid day or stale scope | FinancialDateTests, TypedIdentityTests, LedgerRecoveryTests.reviewScope |
| Multiple currencies and meaningful movements | LedgerBoundaryTests and LedgerTransferTests |
| Opening and future cutoff | DomainScenarioTests.approvedOpeningExample, LedgerBalanceTests |
| Retry and trash expiry | LedgerRecoveryTests.replayBinding/trashWindow, LedgerLifecycleTests |
| Records retain distinct meaning | FundingTests.goalAndPlanReuseOneAssignment, model inventory |
| Coverage and funding limits | ObligationTests.acceptedCoverageReducesNeedOnce, FundingTests, PlanningLifecycleTests |
| Unknown inputs stay unknown | AssetModelTests, CapitalBoundaryTests |
| Reconciled shares and estimates | SplitBillTests, WorkModelTests, CapitalBoundaryTests |
| Opaque protection records | Inventory inspection and SecurityRecordsTests; no plaintext secret fields or I/O |
| Incomplete feed and consent | ConnectionRecordsTests, AnalysisScopeTests, AnalysisRecordsTests |

## Final gates

Observed final results on 2026-10-03:

| Command | Result |
| --- | --- |
| ./tools/openspec.sh validate implement-business-models --strict --no-interactive | Passed before production edits and after scenario wording review |
| xcodegen generate | Passed; generated project adds the new Core test sources only |
| ./tools/check.sh | Passed: strict specs, 25 tool tests, project parity, 22 skills, privacy manifest, strict SwiftLint/SwiftFormat, 117 host tests in 33 suites with warnings-as-errors |
| ./tools/build.sh | Passed: unsigned Simulator application build |
| ./tools/analyze.sh | Passed: fresh unsigned build-for-testing, compiler coverage of all 107 first-party Swift files, 0 analyzer violations |
| VEYRANDI_SIMULATOR_ID=01E29249-CC31-49C5-B1E2-FDE826581239 ./tools/test-ios.sh | Passed all lanes on dedicated Veyrandi iOS 27 Validation, profile xcode27-ios27; Core 117 tests, typography 1 test, UI 1 test, e2e 1 test, snapshot layer 6 tests |
| autoreview --mode local with output paths under /tmp/business-model-review.dlpUzU | Exit 0; TruffleHog clean; two complete bounded review passes, 0 accepted/actionable findings |
| git diff --check and intended diff review | Passed; no unrelated paths or dependency/entitlement changes |

Logs are under .local-output/business-models/. Fresh analysis output is under
.local-output/static-analysis.g4LRTL/. The complete Simulator result is
.local-output/tests-all-20261003T184958Z-5168.xcresult. Normal screenshot comparison
was used; no references were recorded or accepted.

The first combined formatting gate found a SwiftFormat/SwiftLint conflict on
multiline singleton literals; named input values fixed it. Initial analysis found
an unused Foundation import after a model file split; removal fixed it. Both gates
were rerun and passed on the final source. These failures are not TDD red evidence.

The structured review used the default engine/model/priority, with tools and web
available. Its files are external temporary artifacts; no review JSON or secrets
are staged. No accepted finding remained after the parent/worker model checks.
Documentation and the generated graph do not need a separate behavior-red cycle;
project parity, specification checks, formatting and actual builds validate them.

## Scope freeze for structured review

Original request: implement all business model structures in code with sub-agents,
then commit on main and push. Owner boundary: Core Domain sources, Core tests,
model inventory/status documentation, OpenSpec change and generated test graph.
Runtime services and screens are excluded. The checkout started clean on main at
0fc780f401f25823e54ab78451bc243d8bf3584b. No unrelated changes are present.

Frozen baseline: 65 production Domain Swift files, 5857 nonblank non-comment production lines.
The generated project adds Core test sources only; project.yml and Package.swift
have no dependency or target changes.

Archive completion: 17/17 tasks complete; five ADDED capability specs synchronized
and archived with ./tools/openspec.sh archive implement-business-models --yes.
The post-archive strict specification/archive-task gate passed.
