# Tasks

## 1. Characterization

- [x] 1.1 Extend `CardFundingRequestTests.manyLinksAreAcceptedAndSummarizedInOneRun` (2000 links, count unchanged) to pin the summary value, the gaps, the input count of the context for each record type, the canonical input order, and the full captured inputs of the new link, its use and allocation, the card unit and the last purchase. Run it on the unchanged source and record green and the time.
- [x] 1.2 Add `CardFundingRequestTests.purchasePaidByTwoCardsCapsEachCardAndTheActual` for the two-card scenario. Run it on the unchanged source and record green.
- [x] 1.3 Record the Time Profiler breakdown and the time of the 2000-link test and of a 4000-link run before the change.

## 2. Capture

- [x] 2.1 Capture all records of the card summary in one `capturing` call. Run the card funding tests and record green and the time.
- [x] 2.2 Build the order key of each context input once in `FinancialCalculationContext.init`. Run the calculation context and card funding tests and record green and the time.

## 3. Coverage

- [x] 3.1 Convert each link of the actual once in `CardFundingValidation.coverage` and make the actual amount exact once. Run the card funding tests and record green and the time.
- [x] 3.2 Add `ExactRationalTests.zeroSum` and run it on the unchanged arithmetic. Return the other operand for a zero operand in `ExactRational.adding`. Run the numeric and funding tests and record green and the time.

## 4. Verification

- [x] 4.1 Record the Time Profiler breakdown and the time of the 2000-link test and of a 4000-link run after the change.
- [x] 4.2 `swift test --jobs 3 -Xswiftc -warnings-as-errors` passes for the whole package.
- [x] 4.3 `./tools/lint.sh` passes.
- [x] 4.4 `./tools/openspec.sh validate fix-card-funding-repeated-work --strict --no-interactive` passes.

## 5. Review corrections

- [x] 5.1 Pin the purchase cap across two cards with a direct consumption. Run it on the HEAD versions of the four changed sources (green), and on a regression that adds only same-binding links to the actual total (red).
- [x] 5.2 Derive the input count from the link count, pin the revisions, and rename the capture helper.
- [x] 5.3 Correct the documents: seven capture calls, the input count limit in the risks, the overflow order of the card sum, the zero representation, one sample count, and a MODIFIED "Card funding capture" requirement.
- [x] 5.4 Run the full package tests, lint and strict validation again on the final tree.
