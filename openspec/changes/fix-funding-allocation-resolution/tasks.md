# Tasks

## 1. Profile

- [x] 1.1 Record a Time Profiler trace of `CardFundingRequestTests.manyLinksAreAcceptedAndSummarizedInOneRun` at 1000, 2000 and 4000 links (temporary override, reverted) and record the share and growth of `resolveAllocations` in evidence.md.

## 2. Characterization

- [x] 2.1 Add `FundingEngineTests.mixedAllocationsKeepTheirExactRun` with hand-worked values for every public `FundingRun` value, and observe it green on the unchanged source.

## 3. Repeated work in `resolveAllocations`

- [x] 3.1 Compute one remainder per allocation, total the reserves per currency and source, convert and draw each total once, and skip the subtraction of a zero consumption. Verify that `mixedAllocationsKeepTheirExactRun` and the funding and card funding suites stay green.
- [x] 3.2 Run two mutations of the new code (always reuse the recorded remainder; add totals without the factor) and observe that `mixedAllocationsKeepTheirExactRun` fails for each, then restore the code.
- [x] 3.3 Profile the test again at 1000, 2000 and 4000 links and record the result in evidence.md. The test keeps 2000 links.

## 4. Verification

- [x] 4.1 `swift test --jobs 3 -Xswiftc -warnings-as-errors` passes for the whole package, with the time of the 2000-link test before and after the change under the same command.
- [x] 4.2 `./tools/lint.sh` passes.
- [x] 4.3 `./tools/openspec.sh validate fix-funding-allocation-resolution --strict --no-interactive` passes.

## 5. Review corrections

- [x] 5.1 Pin the backing amounts, coverage row count, source capacities and exact unassigned amount, add `reserveSourceChecksKeepTheirOrder`, and observe both tests green on the unchanged code and on the changed code.
- [x] 5.2 Run `./tools/check.sh` in full after `pin-xcode-project-checkout-name` fixes the stale project check.
