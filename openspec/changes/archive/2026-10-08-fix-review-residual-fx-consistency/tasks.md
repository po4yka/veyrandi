# Tasks

## 1. F169 remainder: credential store failures in reads

- [x] 1.1 Add tests in `Tests/VeyrandiApplicationTests/Exchange` for the scenarios "Locked store without a cache", "Locked store with a cached table" and "Rejected key stays unauthorized". Observe red against a mutation that maps the credential store error to unauthorized, or fix the source if they fail at HEAD.
- [x] 1.2 Keep the typed error end to end. Expected: no source change. Check: the tests of 1.1 pass without the mutation.

## 2. Cache write paths

- [x] 2.1 Add tests for the scenarios "Failed refresh writes nothing", "Table of another source", "Older refresh result" and "Empty refresh result" through `FXRateService.read`. Observe red against a mutation of each guard, or fix the source if they fail at HEAD.
- [x] 2.2 Keep the guards. Expected: no source change. Check: the tests of 2.1 pass without the mutation.

## 3. F158 cache key

- [x] 3.1 Confirm at HEAD that `FXQuery.cacheKey` omits the currency set and that the existing cache and coalescing tests cover it. Record the result as already fixed. TDD is not applicable to a confirmation.

## 4. Funding exchange selection contradiction

- [x] 4.1 Add tests for the scenarios "Conflicting same-day pair" (goal progress context) and "Second rate for one ordered pair in a funding read" (funding read) next to `directRateWinsOverNonReciprocalSameDayInverseAtEvaluation`, plus a goal progress test that the direct quote wins. Observe red under a mutation of each rule; no source change was needed.
- [x] 4.2 Apply the MODIFIED requirement in the delta and correct the sentence in `docs/financial-engines.md`. TDD is not applicable to the text; the check is `./tools/check-specs.sh` and strict validation.

## 5. Verification

- [x] 5.1 `swift test --jobs 4 -Xswiftc -warnings-as-errors` passes.
- [x] 5.2 `./tools/lint.sh` passes.
- [x] 5.3 `./tools/openspec.sh validate fix-review-residual-fx-consistency --strict --no-interactive` passes. `./tools/check-specs.sh` reports this change as passing; its only failure is the archived change `2026-10-08-fix-review-reporting-ui-app` (tasks 30.5 and 30.6, which need a Simulator run and the merge with `feat/summary-card`). That failure comes from `origin/main` and is outside this change.
- [x] 5.4 The working tree is clean.
