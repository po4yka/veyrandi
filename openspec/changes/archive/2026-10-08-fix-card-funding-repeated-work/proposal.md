# Proposal

## Why

`CardFundingRequestTests.manyLinksAreAcceptedAndSummarizedInOneRun` accepts one purchase on a card with 2000 links and then summarizes the card. It takes about 2.2 s alone in a debug build. A Time Profiler trace shows two costs that grow linearly with the links and repeat work: `CardFundingCapture.context` calls `FinancialCalculationContext.capturing` seven times, and each call validates and sorts every input captured so far again; `CardFundingValidation.coverage` converts each link amount twice and makes the actual amount exact twice for each link, and each of its sums starts with a full exact addition to zero. The sort of the context also builds two order strings for each comparison.

## What Changes

- `CardFundingCapture.context` builds the input records of all record groups first and captures them in one `capturing` call. The captured inputs do not change.
- `CardFundingValidation.coverage` converts each link of the actual once and adds it to the actual total and, for the same binding, to the card total in one pass. It makes the actual amount exact once. The results and errors do not change.
- `ExactRational.adding` returns the other operand when one operand is zero, as `multiplied` already returns zero for a zero operand. The general path gives the same representation for a zero operand, so every sum stays the same.
- `FinancialCalculationContext.init` builds the order key of each input once before it sorts the inputs. The order does not change.
- Characterization tests pin the current summary value and captured context of the 2000-link card, and the coverage results of one purchase that two cards pay with several links each, before the source changes, and a numeric test pins a zero sum of a fraction that is not a decimal.
- `FundingBackingState.resolveAllocations`, which the same test also reaches through `FundingEngine.evaluate`, stays out of scope. The active change `fix-funding-allocation-resolution` owns it.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: MODIFIED requirement "Card funding capture" to capture all records of the read in one pass, and ADDED requirement "Card funding coverage with one conversion per link".

## Impact

`CardFundingCapture.swift`, `CardFundingValidation.swift`, `FinancialCalculationContext.swift`, `RationalArithmetic.swift`, `CardFundingRequestTests.swift`, `ExactRationalTests.swift`. No public API change, no production dependency, no schema, no migration path and no compatibility shim.
