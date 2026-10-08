# Evidence

This is performance work without a behavior change, so no slice has a behavior red run. Each slice starts with characterization tests that pin the current results on the unchanged source and stay green through the change. A wall-clock bound is not asserted; the times below are the only evidence for the cost. Times come from a debug build on the worktree head `b1e3079`, with the single test run alone (`swift test --skip-build --filter 'CardFundingRequestTests/manyLinks'`) unless stated. The traces use the `xcrun xctrace record --template 'Time Profiler'` recipe of the request on `swiftpm-testing-helper`, exported with the `time-profile` table and aggregated by inclusive samples of 1 ms. The worktree does not contain the active change `fix-funding-allocation-resolution`, so `FundingBackingState.resolveAllocations` stays in every trace below.

| task | test | command | red | green |
| --- | --- | --- | --- | --- |
| 1.1, 1.2 | CardFundingRequestTests.manyLinksAreAcceptedAndSummarizedInOneRun (2000 links, extended pins) and purchasePaidByTwoCardsCapsEachCardAndTheActual | swift test --skip-build --filter 'CardFundingRequestTests' | not applicable: characterization. The first run on the unchanged source failed only on my input count literal (14014); the per-type counts in the same run passed and sum to 12014, so the literal and the spec scenario were corrected to 12014 | 10 tests pass on the unchanged source: reserve 20.01, debt 40, unreserved debt 19.99, shortage 0, no gaps, 12014 inputs in canonical order with pinned values; two-card reserve 60 and two coverage errors |
| 1.3 | the 2000-link test before the change | single test, 3 runs | | 2.15, 2.15 and 2.25 s without the new pins; 2.30, 2.34 and 2.36 s with them. 4000 links (temporary edit of `count` and its derived pins, reverted): 4.36 and 4.42 s |
| 2.1 | card funding suites | swift test --skip-build --filter 'CardFunding' | | 33 tests in 6 suites pass. Single test: 1.91, 1.91 and 1.92 s |
| 2.2 | calculation, context, capture and card funding suites | swift test --skip-build --filter 'Calculation\|Context\|CardFunding\|Capture' | | 230 tests in 58 suites pass. Single test: 1.80, 1.81 and 1.83 s |
| 3.1 | funding and card suites | swift test --skip-build --filter 'CardFunding\|CardPayment\|Funding' | | 123 tests in 27 suites pass. Single test: 1.71, 1.72 and 1.72 s |
| 3.2 | ExactRationalTests.zeroSum, then the numeric and funding suites | swift test --skip-build --filter 'ExactRationalTests', then --filter 'Rational\|Numeric\|CardFunding\|CardPayment\|Funding' | not applicable: characterization, green on the unchanged arithmetic | 154 tests in 35 suites pass. Single test: 1.58, 1.63 and 1.64 s |

## Profile before and after

Inclusive samples for the 2000-link test. Before: unchanged source without the new pins, 2301 samples. After: final source with the new pins (the pins cost about 45 samples), 1767 samples.

| frame | before | after |
| --- | --- | --- |
| test body | 2147 | 1626 |
| `CardFundingValidation.validate` | 593 | 381 |
| `CardFundingValidation.coverage` | 551 | 336 |
| `CardFundingValidation.context` (capture) | 540 | 162 |
| `FinancialCalculationContext.init` | 487 | about 120 |
| `ExactRational.adding` (whole test) | 449 | 288 |
| `FundingBackingState.resolveAllocations` (out of scope) | 753 | 775 |

In the coverage check the zero additions are gone. What remains is `PlanningValidation.total` (114 samples, money sums from zero, see design.md non-goals), the capacity division and multiplication (98 samples), the decimal to rational conversions (52 samples) and one conversion for each link (23 samples). In the capture, 43 samples make each money value exact only to read its unit for the scope check.

## Final gate

| command | result |
| --- | --- |
| single 2000-link test on the final source | 1.65, 1.67 and 1.72 s, and 1.58, 1.61 and 1.67 s after the review corrections (before: 2.30 to 2.36 s with the same pins) |
| 4000-link run on the final source (temporary edit, reverted) | 3.25 and 3.31 s (before: 4.36 and 4.42 s); the cost still doubles with the links |
| swift test --jobs 3 -Xswiftc -warnings-as-errors | pass on the final tree after the review corrections: 1688 tests in 278 suites, plus 9, 178 and 91 tests in the other targets; log in `.local-output/fix-card-funding-repeated-work-swift-test.log` |
| ./tools/lint.sh | pass, no output, after three fixes: a sixth `coverage` parameter (removed, see design.md), a test line of 121 characters, and a one-element literal that SwiftLint and swift-format format differently (now a named constant) |
| ./tools/openspec.sh validate fix-card-funding-repeated-work --strict --no-interactive | valid |
| ./tools/check-specs.sh | 38 passed, 0 failed |

Not run: `./tools/analyze.sh`, `./tools/build.sh` and the Simulator lanes. The change touches only Core sources and Core tests and no module, API or build graph.

## Review corrections

A separate code review approved the change and confirmed equal results, order and coverage errors for every valid read. It found one medium gap: no assertion separated the purchase cap from the card cap across two cards. `purchasePaidByTwoCardsCapsEachCardAndTheActual` now adds a direct consumption of 30 USD with links of 30 and 40 USD, and expects a 0.01 USD request for the first card to fail, although that card holds only 30 of its 60 USD.

| check | command | result |
| --- | --- | --- |
| new pins on the original code | the four changed sources replaced by their `HEAD` content (`git diff --name-only -- Sources` empty), then swift test --skip-build --filter 'CardFundingRequestTests\|ExactRationalTests'; sources restored | 17 tests in 2 suites pass |
| new pin catches the regression | `coverage` changed to add only same-binding links to the actual total, then swift test --skip-build --filter 'CardFundingRequestTests\|CardFundingTests\|CardFundingBoundaryTests'; source restored | red: 1 issue, only at the new assertion (CardFundingRequestTests.swift line 370); the 21 other tests pass |
| test pins | swift test --skip-build --filter 'CardFunding\|ExactRational' | 41 tests in 8 suites pass with the input count derived from the link count (`6 * count + 14`) and every input at revision `.initial` |

The documents now state seven capture calls, the input count limit as a second double-fault case, the possibly earlier overflow of a card sum, why every zero is 0/1, and one sample count. The capture part of the spec delta is a MODIFIED "Card funding capture" requirement, and the clause that no scenario could check was removed.
