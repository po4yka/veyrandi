> Naming notice (2026-10-06): Product names, paths, and command examples
> below use the current Veyrandi identity. These are normalized historical
> examples, not new command runs. Recorded dates and outcomes are unchanged.
> The original text is retained in `.local-output/veyrandi-rename/originals/`.

# Exact numeric evidence

Observed on 2026-10-04 in `~/GitHub/veyrandi`, branch `main`.
This file covers the numeric worker's owned exact kernel, units, intervals,
public tests and numerical contract. The parent owns the money bridge and final
repository acceptance. No commit or push was made by this worker.

## Test environment and public boundary

Tests use Swift Testing through the public `VeyrandiCore` API. During parallel
work, `.local-output/numeric-contract` contained symlinks to the actual finite
decimal primitives and scalar numeric source files, plus actual scalar test
files. `.local-output/numeric-domain-contract` uses the complete actual Core
source directory and the actual Numerics test directory. Neither package has
replacement domain types, copied implementation, mocks or final stubs.

The scalar TDD command form was:

```sh
swift test --package-path .local-output/numeric-contract \
  --scratch-path .local-output/numeric-build --filter <test-or-suite>
```

The later unit TDD command was:

```sh
swift test --package-path .local-output/numeric-domain-contract \
  --scratch-path .local-output/numeric-domain-build --filter NumericUnitTests
```

All red results below compiled and ran a public test before the corresponding
fix. Local logs retain the reported assertion or unexpected thrown error.
Transient compiler failures while parallel files and throwing test arguments
were incomplete are excluded from red evidence.

## Vertical red/green slices

| Public test | Observed red | Minimal rule added | Observed green | Local log stem |
| --- | --- | --- | --- | --- |
| `ExactRationalTests.canonicalFraction` | 3 assertions: `2/6` did not equal canonical `1/3` | Reduce numerator/denominator; normalize finite decimals | 1 test passed | `numeric-canonical` |
| `ExactRationalTests.recurringFractionSum` | 3 assertions: `1/3 + 1/6` did not retain reduced `1/2` | Reduce the exact sum | Selected test passed | `numeric-sum` |
| `ExactRationalTests.zeroDivision` | 2 assertions: expected denominator/divisor failures were absent | Explicit zero guards | 3 rational tests passed | `numeric-zero` |
| `RationalResourceTests.cancellationBeforeGrowth` | Test threw `outOfRange("rational representation")` for reducible accepted operands | Denominator GCD and cross-cancellation before growth | 1 test passed, 3.777 seconds | `numeric-cancellation` |
| `DecimalQuantizationTests.exactHalfEven` | `3/8` returned `0.37` instead of `0.38` | Exact remainder/complement and odd quotient tie rule | 1 test, 4 cases passed | `numeric-rounding` |
| `DecimalQuantizationTests.directedRounding` | 4 assertions: floor, ceiling and away-from-zero had truncation behavior | Sign-aware directed increment | 2 tests, 11 parameter cases passed | `numeric-directed` |
| `NumericIntervalTests.orderedBounds` | Reversed bounds were accepted | Exact ordered comparison | 1 test passed | `numeric-interval-order` |
| `NumericIntervalTests.outwardContainment` | `[1/6,5/6]` became `[0.17,0.83]`, which excluded bounds | Floor lower and ceiling upper independently | 2 tests passed | `numeric-interval-outward` |
| `NumericUnitTests.incompatibleUnits` | 3 assertions: EUR/USD and month/day addition or subtraction were accepted | Matching unit requirement before arithmetic | 1 test passed | `numeric-unit` |

Each log pair is `.local-output/<stem>-red.log` and
`.local-output/<stem>-green.log`. The expected failures were not compiler errors,
skipped tests or deliberately restored defects. The resource red is a behavioral
failure from an unexpected error after successful compilation.

## Independent regression vectors

The later cases passed with the already implemented public rules. They are green
regressions, not additional claimed red cycles. In particular, no separate
near-tie red was observed after the half-even fix. This is a process-evidence
limitation for the wording of task 1.3, not an untested behavior.

- `signedArithmetic`: `2.5 + (-0.75) = 1.75`, difference `3.25`, product
  `-1.875`; the sign-reversed pair and zero pair also satisfy commutativity,
  inverse addition, nonzero multiply/divide cancellation and double negation.
- `recurringNearTie`: with `e = 1/(3*10^40)`, exact `1.005-e` rounds to `1.00`,
  and `1.005+e` rounds to `1.01`. Their negatives give `-1.00` and `-1.01`.
  Exact comparisons confirm which side of the tie each operand occupies.
- `scaleAndRepresentation`: scales -1 and 128 fail; scales 0 and 127 work for
  representable exact outputs. Exact 12.5 reports `wasRounded == false`.
  Quantizing `1/3` to 127 places returns the finite decimal `precisionLoss`
  failure instead of a second silent rounding step.
- `checkedBoundary`: construct `10^4064` by five repeated squares of `10^127`,
  then multiply by `10^31`. The accepted `10^4095` has 4,096 digits. Multiplying
  it by 10 returns the typed resource failure; its canonical input strings stay
  unchanged.
- `cancellationBeforeGrowth`: for `h = 10^4064`, `(h+1)/h` multiplied by its
  reciprocal is exactly one, and subtracting itself is zero. Cancellation avoids
  a product that would exceed the bound.
- `comparisonWithoutGrowth`: `(h+1)/h > (h+2)/(h+1)`, with reversed order for
  their negatives. Comparison succeeds without constructing their oversized
  cross products.
- `sameUnitsAndRatios`: EUR 12 plus EUR 8 is EUR 20; 4 hours / EUR 20 retains
  `1/5 hours/EUR`, then applying it to EUR 20 returns 4 hours. Applying it to USD
  fails. A zero denominator quantity also fails.
- `namedAndScopedUnits`: blank count identifiers fail. Item and serving units
  differ. Asset references with the same entity ID in different spaces differ.
- `thirdsAndTypedBounds`: `[1/3,2/3]` rounds outward to `[0.33,0.67]` and retains
  EUR. Negative bounds become `[-0.67,-0.33]`. Mixed currencies fail; equal exact
  bounds remain equal and report no rounding.

## Final owned checks

Observed full owned regression command:

```sh
swift test --package-path .local-output/numeric-domain-contract \
  --scratch-path .local-output/numeric-domain-build
```

Result: 17 tests in 5 suites passed, with the three parameterized tests covering
4 half-even cases, 7 directed cases and 3 signed arithmetic cases. The longest
resource scenario completed in 4.175 seconds. Log:
`.local-output/numeric-regression-green.log`.

After the final source refactor and formatting:

```sh
swift test --package-path .local-output/numeric-domain-contract \
  --scratch-path .local-output/numeric-domain-build -Xswiftc -warnings-as-errors
```

Result: 17 tests in 5 suites passed. Log:
`.local-output/numeric-final-green.log`.

`xcrun swift-format format --in-place <owned-files>` followed by
`xcrun swift-format lint --strict <owned-files>` passed for the 12 owned Numeric
source files and 5 Numerics test files. `swiftlint lint --strict --quiet
--use-script-input-files` also passed with those 17 paths supplied by
`SCRIPT_INPUT_FILE_COUNT` and `SCRIPT_INPUT_FILE_n`. Logs:
`.local-output/numeric-owned-format.log` and
`.local-output/numeric-owned-lint.log`. Parent-owned `MoneyCalculations.swift`
and `QuantizedMoney.swift` were excluded from worker formatting.

The prose contract has no executable behavior. TDD is not applicable to that
file; its API names, defaults and examples were checked against actual source
and public tests. Complete repository, semantic analysis, app build, Simulator
and autoreview evidence remain the parent's combined acceptance responsibility.
