> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Calculation foundation evidence

Date: 2026-10-04. Scope: `Domain/Calculation`,
`Domain/Life/CalculationSnapshots.swift`, owned `Calculation` tests, and
`docs/calculation-foundation.md`. Other agents share the checkout. This record
covers focused TDD, regression checks, and scoped lint only. Parent evidence records combined gates.

## Method

All tests use the public `VeyrandiCore` boundary with real source files. The
local scratch package links the repository Core source directory and the owned
Calculation test directory. It has no fake production modules, service doubles,
skipped tests, or replaced numeric implementation. The separate scratch path
avoids a shared SwiftPM lock. Compiler failures from incomplete concurrent files
and two test syntax errors were corrected and rerun. They are not red evidence.

The base command was:

```sh
swift test --package-path .local-output/calculation-package \
  --scratch-path .local-output/calculation-build
```

The first four slices added `--filter CalculationBasisTests`. Later commands ran
all tests in this owned scratch package. Focused commands support TDD; they do
not substitute for the repository completion gates.

## Observed pre-implementation assertion red and green

| Public assertion slice | Red observation | Green observation |
| --- | --- | --- |
| `commonReadRejectsMixedGeneration` | Mixed read returned a basis; one expected-error assertion failed (`calculation-basis-red.log`) | One test passed (`calculation-basis-green.log`) |
| `duplicateFieldNamesCannotChooseAnArbitraryValue` | Duplicate amount fields were accepted; one assertion failed (`calculation-fields-red.log`) | Two tests passed (`calculation-fields-green.log`) |
| `queryMembershipRejectsUnrelatedCapturedValues`, `forecastRequiresAnExplicitBound`, `aLiteralCannotHideSelectedMissingData` | A valid exact division/rounding program passed, while these three assertions failed (`calculation-execution-red.log`) | Eight tests passed (`calculation-execution-green.log`) |
| `unreachableStepsCannotContaminateOutput` | Unreachable step executed and returned a result; one assertion failed (`calculation-graph-red.log`) | Eleven tests passed (`calculation-graph-green.log`) |
| `missingInputsDoNotHideForeignDeclaredSumUnits`, `callerCannotDisableTheExecutionResourceCeiling` | Foreign declared unit and unbounded limits were accepted; two assertions failed (`calculation-scope-red.log`) | Thirteen tests passed (`calculation-scope-green.log`) |
| `explicitMissingFieldRemainsInBasisCoverage` | Declared missing field was absent from global coverage; one assertion failed (`calculation-missing-field-red.log`) | Nineteen tests passed (`calculation-missing-field-green.log`) |

## Mutation and regression verification

The following failures were observed with implemented behavior temporarily
removed, then restored. These checks demonstrate that the assertions detect
regressions. They are not evidence of pre-implementation TDD.

| Public assertion | Mutation failure | Restored behavior |
| --- | --- | --- |
| `missingBankDateAndMissingSelectionRemainVisible` | Both coverage gaps were absent; two assertions failed (`calculation-dates-red.log`) | Three tests passed (`calculation-dates-green.log`) |
| `unresolvedDependencyCannotBeDeclaredComplete` | Missing dependency gap was absent; one assertion failed (`calculation-dependency-red.log`) | Basis suite passed in the next execution green run |
| `missingDependencyMustValidateBothReferenceScopes` | Local owner with foreign dependency returned an unavailable result instead of a scope error; one assertion failed (`calculation-gap-scope-red.log`) | Restored scope check passed in the subsequent missing-field and final runs |

The date and unresolved-dependency implementations were written during attempts
that first stopped at compiler errors. Before a compiling assertion failure was
observed, their coverage calls were temporarily disconnected. The resulting
failures therefore count as mutation verification, not test-first red evidence.
The missing-dependency scope check removed an existing dependency guard and then
restored it. Logs are local artifacts under `.local-output/` and are not shipped
records.

## Test-first evidence gap for snapshot saving

Task 3.5 has no observed assertion-red before the snapshot-saving freshness guard
was implemented. `exactDivisionAndNamedRoundingHaveAnExecutionTrace` was added
after `makeSnapshot` already checked the current read basis. Its first compiling
execution passed the saved-basis assertions and stale-generation rejection.
The earlier mixed-read red concerns basis construction; it does not prove
snapshot-saving TDD. No existing guard was removed to fabricate saving evidence.

The final regression run proves that a current evaluation can create a snapshot
and that saving with a changed store generation throws `conflict`. It also checks
that the snapshot retains the executed output and full basis. The absence of
pre-implementation saving red is a process evidence gap, even though these
regression assertions pass. Task 3.5 must not be described as fully observed
red-green TDD.

## Final owned checks

After the implementation, regression additions, and lint changes:

```sh
swift test --package-path .local-output/calculation-package \
  --scratch-path .local-output/calculation-build -Xswiftc -warnings-as-errors
```

Observed: exit 0; 20 tests in six suites passed
(`.local-output/calculation-final.log`). These tests include exact `10/3` followed
by explicit scale-two rounding (`3.33`), retained denominator `3`, dimensional
hourly ratios, explicit USD-to-EUR rate evidence, unit and currency errors, zero
division, strict and partial coverage, known/missing sibling fields, bounded
forecast dates, future financial actual exclusion through earlier booking,
cycle rejection, asset/gap scope, and stale-generation snapshot saving.

Scoped SwiftLint used `SCRIPT_INPUT_FILE_COUNT` and absolute
`SCRIPT_INPUT_FILE_n` paths for only owned Swift source and test files:

```sh
swiftlint lint --strict --quiet --use-script-input-files
```

Observed: exit 0 (`.local-output/calculation-lint.log`). Formatting used
`xcrun swift-format format --in-place` on these owned files, followed by scoped
SwiftLint corrections. The documentation change needs no behavior TDD beyond
its implemented contract; its links and content were inspected.

## Scenario coverage and boundary

- Resolved read: one space/store/principal/generation/access revision; matching
  source revision; duplicate fields and unrelated capture rejected.
- Date and membership: selected missing records and dates remain explicit;
  dependencies remain captured; future eligibility requires a bounded forecast
  or scenario interval; balance dates remain financial.
- Execution: stable bounded DAG; exact arithmetic and dimensional quantities;
  explicit conversion and rounding; invalid programs fail without snapshots.
- Coverage: strict unknown results remain unavailable; partial sums retain every
  identified omission; unused selected gaps cannot become complete evidence.
- Snapshot: only evaluation creates it; basis, program, exact result, and trace
  remain immutable; saving requires a current read basis and matching space.
- Disclosure: all basis inputs remain exposed to the parent's context-scope
  validation, including unused fields and dependency inputs.

No recurrence, budget, forecast generator, amortization, investment-return,
statistical provider, storage transaction, authorization service, persistence,
or selective cache was implemented in this scope. A trusted adapter must provide
consistent reads and advance store/access generations. The current foundation
checks that assertion; it cannot prove external state or authority.
