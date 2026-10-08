# Design

## Context

See proposal.md, Why. The test calls `CardFundingEngine.accept` and then `CardFundingEngine.summary` on a read with 2000 links, 2001 purchases and about 4000 allocations and uses. Both entry points validate every link, and the summary also captures every record of the read. A trace of the test before the change (2301 samples of 1 ms) shows `CardFundingValidation.coverage` at 551 samples and `CardFundingCapture.context` at 540 samples. The capture cost is almost all in `FinancialCalculationContext.init`: 286 samples sort the inputs, and 102 samples make money values exact for the scope check. `FundingBackingState.resolveAllocations` (753 samples) belongs to the active change `fix-funding-allocation-resolution`.

## Goals / Non-Goals

Goals: remove the work that the capture and the coverage check repeat for each record group or for each link, and keep every result, input order and coverage error.

Non-goals: a faster exact arithmetic library, `FundingBackingState.resolveAllocations`, and a change to the per-link validation that each public entry point needs. `PlanningValidation.total` also starts each money sum at zero (114 samples in the coverage check of the final trace). A shortcut there returns the stored decimal instead of a normalized one, and a parallel change adds a public `ExactDecimal.decimalValue` that shows that representation, so it stays out of scope.

## Decisions

1. One capture call. `CardFundingCapture.context` concatenates the records of all groups in the current group order and calls `capturing` once. Each `capturing` call merges into a dictionary of all inputs so far and then runs the validating initializer, which checks and sorts every input. Seven calls (bindings and links shared one) repeat that work for the inputs of earlier groups: about 28000 checked inputs, 2.3 times the final 12014, for this read. The merge visits the records in the same order, and the context sorts its inputs, so the captured context is equal. Alternative: a context builder that defers the validation over several calls. It adds a second public capture API for one caller.

2. One conversion for each link of an actual. `coverage` converts each candidate once and adds the value to the actual total and, when the candidate has the same binding, to the card total. It makes the actual amount exact once. The conversions are the same calls on the same candidates in the same order, so a conversion error comes from the first candidate that fails, as before. The card partial sums use the same operands in the same order as the old second loop, so a card sum overflow is the same error; it can only come earlier, before the binding lookup and the money totals, and only when the card sum overflows the representation (denominators near 4096 digits) while the actual total does not. No decimal or rate of a real read reaches that limit. Alternative: cache the coverage facts of each actual for all its links. It removes more work only when many links share one actual, and it adds state to the index. A binding parameter was tried and removed: the binding lookup is two dictionary reads (1 sample), and the parameter exceeds the lint limit of five parameters.

3. Order keys built once. `FinancialCalculationContext.init` sorts by `calculationOrder`, which builds two strings for each comparison. The initializer now builds the key of each input once and sorts the pairs. The keys and the stable sort are the same, so the order is the same. This change helps every engine that captures a context.

4. Zero shortcut in `ExactRational.adding`. Each coverage sum starts at zero and the direct consumption is usually zero, so three of the four exact additions for a link had a zero operand. Every zero is 0/1: the decimal initializer, `reduced`, `adding` and `multiplied` return the canonical zero, and `negated` keeps the denominator. For a 0/1 operand the general path finds a common divisor of 1, multiplies by 1 and cancels by 1, so it returns the representation of the other operand, reduced or not, and it cannot throw. The shortcut returns that operand directly. The result is the same for every input, and every caller that sums from zero gains.

## Risks / Trade-offs

- [The one-pass capture builds all records before it merges them] → When one read has two faults, a record of another space in a later group and a conflicting duplicate record in an earlier group, the summary reports the scope error instead of the conflict. In the same way, a read with more than 100000 captured inputs and one of these faults now reports the scope error or the conflict instead of the input count error, because the count is checked once after all records. Each pair still rejects the read. `FundingRead` already rejects duplicate IDs and records of another space in each funding group, so only a trashed binding of another space and a duplicate event child remain as such faults.
- [The card summary still validates every link and evaluates the funding read] → The cost stays linear in the links. The constant is set by the exact arithmetic, which stays out of scope.

## Migration Plan

None. The change has no stored data and no public API change.
