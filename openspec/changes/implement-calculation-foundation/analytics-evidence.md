> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Analytic boundary evidence

Observed on 2026-10-04. Ownership: `Domain/Analytics`, its public-boundary tests,
and `docs/numerical-analytics.md`. Other workers share the checkout. No ledger,
calculation program, crypto, network, dependency, migration or Git action is
part of this worker's edits.

## Test environment

The ignored `.local-output/analytics-package` SwiftPM package symlinks the real
owned source and test directories. It does not copy implementation code, inject
stubs, or use focused tests as final repository acceptance. It avoids concurrent
workers' package locks and intermediate source changes. Test imports use the
public `VeyrandiCore` module boundary.

The common focused command prefix was:

```sh
swift test --package-path .local-output/analytics-package \
  --scratch-path .local-output/analytics-swift --filter <test-or-suite>
```

## Observed vertical red/green slices

Each row below identifies the actual filter argument to the common command.
The red commands compiled and failed an assertion. They were not compiler
errors or intentionally empty validators.

| Filter | Observed red | Minimal correction and observed green |
| --- | --- | --- |
| `finiteValuesUseCanonicalZero` | Existing finite scalar validation retained negative zero; expected positive zero sign failed | Canonical zero assignment; 1 test passed |
| `evaluationBoundsRejectNegativeError` | Negative error failed as `invalidInterval`, not the required `invalidErrorBound` | Reject negative error at the estimate boundary; 1 test passed |
| `uncertaintyCannotCollapseToAnExactZero` | Error `1e-20` around value `1` collapsed both bounds to `1`; two inequalities failed | Expand positive-error bounds outward; 1 test passed |
| `toleranceRequiresAPositiveFiniteBudget` | Zero absolute and relative budgets were accepted | Require a positive budget; 1 test passed |
| `BracketedRootSolverTests` | Working nominal bisection passed the square-root vector but treated a zero midpoint with error `0.1` as exact; explicit rejection assertion failed | Verify full evaluation bounds; exact-zero shortcut requires zero error; both tests passed |
| `rootLocationRadiusRoundsOutward` | The computed radius equalled a nearest-rounded endpoint distance instead of exceeding it | Expand positive radius with `nextUp`, reject overflow, retain singleton zero; 1 test passed |

The first red command also wrote `.local-output/analytics-red-zero.log`; later
results were observed directly in command output. No unobserved log is claimed.

## Scenario coverage and final focused result

Final owned command:

```sh
swift test --package-path .local-output/analytics-package \
  --scratch-path .local-output/analytics-swift -Xswiftc -warnings-as-errors
```

Observed: 14 tests in 2 suites passed before final formatting. The same command after final formatting passed all 14 tests
in 2 suites at 10:38:39 local command timestamp (no warnings). Coverage:

- `finiteValuesUseCanonicalZero`: finite input, NaN/infinity rejection, canonical zero.
- `evaluationBoundsRejectNegativeError`: retained bounds and negative-error failure.
- `uncertaintyCannotCollapseToAnExactZero`: sub-ULP positive error and NaN error.
- `toleranceRequiresAPositiveFiniteBudget`: absolute/relative thresholds, invalid budgets and finite-computation failure.
- `rootLocationRadiusRoundsOutward`: outward radius and singleton zero.
- `intervalAndBoundsHaveExplicitRepresentationLimits`: reversed interval, expanded bound overflow, robust extreme midpoint and subnormal radius.
- `rootsRetainConditionalNumericalEvidence`: independent square-root-of-two reference, retained bracket, finite error, method/version, counts and continuity assumption.
- `uncertainMidpointCannotClaimAnExactRoot`: nonzero error around zero, retained final bracket and counts.
- `failuresKeepSearchEvidenceWithoutGlobalClaims`: no bracket, one-iteration nonconvergence and tangent-root limitation.
- `endpointsAndMultipleRootsDoNotClaimUniqueness`: exact endpoint and one of several roots without a uniqueness field.
- `uncertainEndpointAndFiniteEvaluationFailuresAreVisible`: nominal sign insufficient; failed nonfinite evaluation counted without a result.
- `aNarrowVerifiedBracketCanKeepAnUncertainResidual`: explicit location budget permits a retained uncertain residual.
- `representationStagnationAndLimitsAreExplicit`: adjacent representable endpoints and limits outside `1...4096`.
- `overflowingBoundsAndToleranceCannotProduceInfiniteRootEvidence`: typed failures with retained finite endpoint evidence.

## Owned formatting and lint

Ran `xcrun swift-format format --in-place` on the five owned sources and two
owned tests. The first positional-path SwiftLint invocation also selected the
root configured inventory; it was not scoped acceptance. The corrected command
uses `SCRIPT_INPUT_FILE_COUNT=7` and `SCRIPT_INPUT_FILE_0...6` for these exact
owned paths, then runs:

```sh
swiftlint lint --strict --use-script-input-files
```

Observed after import sorting, shortened assumption naming and a split result
signature: **0 violations in 7 files**. No other worker's files were changed.
Full repository checks, analyzer, Xcode build, Simulator acceptance, structured
review and Git publication remain the parent's gates. Documentation describes
implemented APIs and conditional mathematics; production TDD does not apply to
that prose.

Final owned formatter validation: `xcrun swift-format lint --strict` on the same
seven files exited 0 without diagnostics. Owned source review found no IO,
posting, exact-money conversion, placeholder implementation or force operation.

After removal of an unused internal point initializer, the same warnings-as-errors
command passed all 14 tests at 10:39:19 local command timestamp. The seven-file
strict SwiftLint command again reported 0 violations.
