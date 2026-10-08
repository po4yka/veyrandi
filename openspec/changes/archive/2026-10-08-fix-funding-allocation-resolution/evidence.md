# Evidence

TDD applies as a characterization slice, because the change keeps behavior. The first test pins the current results on a mixed input and stays green through the change. No wall-clock bound is asserted. Times come from a debug build on one machine. Profile samples come from `xcrun xctrace record --template 'Time Profiler'` on the single test and are about 1 ms each. Logs are in `.local-output/`.

## Profile

The link count came from a temporary environment override in `manyLinksAreAcceptedAndSummarizedInOneRun`. The override was reverted, and the test keeps `count = 2000`.

| links | test before | `resolveAllocations` before | test after | `resolveAllocations` after |
| --- | --- | --- | --- | --- |
| 1000 | 1080 | 378 | 863 | 171 |
| 2000 | 2148 | 746 | 1771 | 347 |
| 4000 | 4383 | 1562 | 3468 | 678 |

Both columns grow about 2 times per doubling, so the cost was linear before the change and no quadratic scan exists at this head. It was repeated per-allocation work. Before the change at 2000 links, `remaining(after:)` used 382 samples: 179 in `PlanningValidation.total` and 177 in `Money.subtracting`, mostly a subtraction of zero for the 2001 allocations without uses, done twice per allocation. `reserve` used 293 samples: 112 in the source subtraction, 73 in two rational conversions per reserve, and the rest in the addition to the assigned amount. `FundingUseResolution.effective` used 58.

After the change at 2000 links, the 347 samples are `remaining(after:)` 108 (mostly the sum of the 2000 uses of the source allocation), one rational addition per reserve, and `effective` 57. The largest parts of the test are now `CardFundingValidation.coverage` (563, 30 percent) and `CardFundingValidation.context` (552, 29 percent, almost all `FinancialCalculationContext.capturing`). This change does not touch them.

## TDD

| step | test | command | result |
| --- | --- | --- | --- |
| characterization | `FundingEngineTests.mixedAllocationsKeepTheirExactRun` | `swift test --skip-build --filter FundingEngineTests` | green on the unchanged source (7 tests). Hand-worked values: available 1085, assigned 242, unassigned 843, shortage 18.50, gaps RUB conversion, ineligible card and missing idle balance, 119 outstanding remainders, 2 coverage rows |
| change | same, plus the funding and card funding suites | `swift test --skip-build --filter 'Funding\|CardFunding\|PlanningLifecycle'` | green: 123 tests in 27 suites |
| mutation | `mixedAllocationsKeepTheirExactRun` with the count check replaced by `false` | `swift test --skip-build --filter 'FundingEngineTests/mixedAllocationsKeepTheirExactRun'` | red: 3 issues (assigned, unassigned, outstanding) |
| mutation | same with the totals added without the reporting factor | same | red: 2 issues (assigned, unassigned) |

The code was restored after each mutation.

## Timing of the 2000-link test

| run | before (detached worktree at b1e3079) | after |
| --- | --- | --- |
| alone, `swift test --skip-build --filter 'CardFundingRequestTests/manyLinksAreAcceptedAndSummarizedInOneRun'` | 2.217, 2.195, 2.172 s | 1.768, 1.765, 1.773 s |
| whole package, `swift test --jobs 3 -Xswiftc -warnings-as-errors` | 7.618, 8.342 s | 7.464, 6.310 s |

Inside the parallel package run, contention from other tests sets most of the time. The about 14.6 s from the request did not reproduce on this machine before the change.

## Review corrections

An independent read-only review confirmed the equivalence of the three decisions and found no blocking defect. After it, `mixedAllocationsKeepTheirExactRun` also pins the backing amounts, the number of coverage rows, and through `@testable import` the source capacities (cash -7.5, euro -10 EUR, savings 1000) and the exact unassigned amount (843). The new `reserveSourceChecksKeepTheirOrder` pins the reserve check order: a reserve without a rate is a gap before its source is read, a reserve in another currency than its source unit fails with `currencyMismatch`, and a missing source unit before that fails with `missingReference("funding source")`. Both tests passed on the unchanged code at b1e3079 (a detached worktree with only the test file copied) and on the changed code. design.md now limits the error-order claim to validation errors.

## Final gate

| command | result |
| --- | --- |
| `swift test --jobs 3 -Xswiftc -warnings-as-errors` | pass at base b1e3079 after the review corrections: 1688 tests in 278 suites, plus 178, 91 and 9 tests in the other targets, no issues |
| `./tools/lint.sh` | pass, no output |
| `./tools/check.sh` | at base b1e3079 it stopped at `tools/verify-project.py` with a stale project, which also fails on a clean b1e3079 and is fixed by `pin-xcode-project-checkout-name`. The remaining steps passed separately: skills, privacy plist, 1688 tests with coverage, production line coverage 96.45 percent against the 96.30 floor. With both changes it passes in full: pass in full after the move onto main at 332506e: "Xcode project matches project.yml.", 188 tool tests, 1691 tests in 278 suites plus 178, 91 and 9 in the other targets, production line coverage 96.46 percent |
| `./tools/build.sh` | pass with both changes at base b1e3079 |
| `./tools/openspec.sh validate fix-funding-allocation-resolution --strict --no-interactive` | valid (`skip_specs: true`) |
| `git diff --check` | pass |

Not run: `./tools/analyze.sh` and the Simulator lanes. The change touches two Core source files and one Core test file, and no API, module or build graph.
