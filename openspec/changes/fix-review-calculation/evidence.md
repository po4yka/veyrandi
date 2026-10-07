# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation-only items and to items that need no code change; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F218 | `CalculationFailureTests.invalidOperandsFailWhetherOrNotASiblingIsMissing` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'CalculationFailureTests\|CalculationArithmeticTests'` | label plus missing input and strict USD sum with an EUR operand and a missing sibling returned unavailable results (2 issues) | pass |
| F238 | `CalculationArithmeticTests.conversionOperandsFailWithTheirOwnError` | same command | scalar amount and label rate both threw `currencyMismatch` instead of `invalidValue` (2 issues) | pass |
| F220 | `CalculationExecutionTests.aDeclaredMissingFieldIsAGapNotALabel` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CalculationExecutionTests` | `datum` of a missing value was a non-nil label "missing field ..." (`datum == nil` failed, 1 issue) | pass |
| F245 | `CalculationFailureTests.unavailableReasonIsBoundedButTheBasisKeepsEveryGap`, `aShortPartialOmissionListHasNoCountEntry` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CalculationFailureTests` | reason held all 25 descriptions (11 parts expected, got 25; 15 id-contains checks failed) | pass; the 3-gap partial list stays unchanged |
| F242 | `CalculationScopeTests.aMissingLiteralMustMatchTheBasisGaps` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CalculationScopeTests` | unrecorded gap literal returned an unavailable result, no error thrown (1 issue) | pass; recorded gap stays unavailable, foreign pointer stays `scopeMismatch` |
| F221 | `CalculationExecutionTests.aLargeSumMatchesATotalComputedDirectlyFromTheFixture` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CalculationExecutionTests` | equivalence guard, not red: unchanged code ran both policies in 1.738 s (debug), so no wrong result | pass in 0.237 s (debug) after the resolver indexes |
| F769 | `CalculationFailureTests.aDanglingStepReferenceHasOnePrecedenceOverUnreachableSteps` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter CalculationFailureTests` | with a third unreachable instruction the error was `invalidValue("unreachable calculation step")`; with two it was `missingReference` (1 issue) | pass; both give `missingReference("calculation step z")` and a clean unreachable step still gives the unreachable error |
