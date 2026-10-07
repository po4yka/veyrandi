# Tasks

Groups follow the issue order of the review file. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. All commands run in the `fix-calculation` worktree. Test paths are under `Tests/VeyrandiCoreTests/Calculation/` unless stated. Group 9 creates `ExchangeSelectionTests.swift` with the baseline cases of group 21 first, so those cases guard the rewrite. Groups 1 to 7 share the existing Calculation test files and a fixture helper. An uncertain issue (F215, F240, F236) is fixed only if its test is red on the unchanged code.

## 1. F218 Operand checks before the missing short-circuit

- [x] 1.1 Add tests in `CalculationFailureTests.swift`: a label literal added to a missing input fails with `invalidValue("quantity operand")` and fails the same way when the input is present; a strict sum that declares USD with an EUR operand and a missing sibling fails with `currencyMismatch`; a valid addition with one missing operand stays unavailable. Red: the first two return an unavailable result today.
- [x] 1.2 Add `requireOperandKinds` to `CalculationArithmetic.apply` before the missing guard, and make `sum` add its present operands before the strict short-circuit. Check: focused `CalculationFailureTests` and `CalculationArithmeticTests` pass. Update the typed execution paragraph in `docs/calculation-foundation.md`.

## 2. F238 Conversion operand errors

- [x] 2.1 Add tests in `CalculationArithmeticTests.swift`: a scalar amount and a label as the rate each fail with an invalid value; EUR 10 with a USD to GBP rate fails with `currencyMismatch`. Red: the first two fail with `currencyMismatch`.
- [x] 2.2 Remove the combined guard in `convert`; the kind check from task 1.2 throws the invalid values, and the guard keeps only the currency comparison. Check: focused `CalculationArithmeticTests` pass.

## 3. F220 Missing field is not a label

- [x] 3.1 Add a test in `CalculationExecutionTests.swift`: a program that reads a declared-missing field returns an unavailable result with that field gap, and a trace operand never contains a label with the text "missing field". Add an `@testable` check that `CalculationInputValue.missing(...).datum` is `nil`. Red: `datum` is a label today (compile error against `nil` comparison counts as red; record it).
- [x] 3.2 Make `CalculationInputValue.datum` return `CalculationDatum?` and update the three callers (`ResolvedCalculationInput`, `FinancialCalculationContext.init`, `CalculationResolver.input`). Check: focused `CalculationExecutionTests` and `CalculationBasisTests` pass.

## 4. F245 Bounded failure text

- [x] 4.1 Add tests in `CalculationFailureTests.swift`: a strict sum with 25 missing inputs gives an unavailable reason with ten sorted descriptions and "and 15 more gaps", and `evaluation.basis.gaps.count == 25`; a partial sum with three omissions lists all three with no count entry. Red: the reason holds all 25 descriptions.
- [x] 4.2 Bound `CalculationProjection.descriptions` to ten entries plus a count line. Check: focused `CalculationFailureTests` pass. Add the bound to the coverage section of `docs/calculation-foundation.md`.

## 5. F242 Missing literals must match the basis

- [x] 5.1 Add tests in `CalculationScopeTests.swift`: a missing literal with a gap that the basis lacks fails with `invalidValue("calculation gap outside basis")`; a literal that repeats a basis gap gives an unavailable result; the existing foreign-pointer literal still fails with `scopeMismatch`. Red: the first returns an unavailable result for an unrecorded gap.
- [x] 5.2 Check literal gaps against `basis.gaps` in `CalculationResolver.value` after the scope check. Check: focused `CalculationScopeTests` and `CalculationFailureTests` pass.

## 6. F221 Resolver lookups

- [x] 6.1 Add a test in `CalculationExecutionTests.swift` with `.timeLimit(.minutes(1))`: a sum of 2,000 operands over 2,000 captured inputs and 500 gaps (strict and partial) returns the total and gap set computed directly from the fixture. Record the run time on the unchanged code. Red: slow rather than wrong; if the measured time is below one second, record that the test is an equivalence guard only.
- [x] 6.2 Build input and gap dictionaries in a `CalculationResolver` initializer and use them in `input(_:)`. Check: focused `CalculationExecutionTests` pass and the time is recorded.

## 7. F769 Graph error precedence

- [x] 7.1 Add tests in `CalculationFailureTests.swift`: instructions {a, b}, output a, a reads unknown z gives `missingReference` with and without a third unreachable instruction; an unreachable instruction without a dangling reference gives `invalidValue("unreachable calculation step")`. Red: the two dangling cases may give different errors; record the actual results.
- [x] 7.2 Check dangling references first in `CalculationGraph.ordered` and count only known ids in `requireReachable`. Check: focused `CalculationFailureTests` pass.

## 8. F23 Entity ordering key

- [x] 8.1 Add a test in `CalculationBasisTests.swift`: two inputs of different record types and several IDs sort by type tag then UUID for any input permutation, and the gap description uses the same key. This test passes today; it is the missing evidence, so no red is expected. Record that in evidence.md.
- [x] 8.2 Document in `docs/calculation-foundation.md` that the order and gap text are in-process and that a persisting adapter stores its own type tag, and list F23 as deferred, not fixed, with the stable-static-tag recommendation for `DomainEntity`, in evidence.md and in the handoff. TDD is not applicable to the documentation sentence.

## 9. F241 Exchange selection cost

- [x] 9.1 Create `ExchangeSelectionTests.swift` with the baseline cases of group 21 (they pass today). Add a test with `.timeLimit(.minutes(1))`: a context with 5,000 rates for 50 pairs converts 5,000 amounts, and every result uses the latest accepted rate of its pair. Record the run time on the unchanged code.
- [x] 9.2 Rewrite `ExchangeSelection.select` as a best-candidate pass and a conflict pass with no sort, add the internal `validatedRates` entry, add the per-pair `ExchangeRateIndex` to the context, and use both in `FinancialCalculationContext.converted` and `PortfolioReturnExchange.convert`. Check: focused `ExchangeSelectionTests`, `CommonFinancialBoundaryTests`, `PortfolioReturnTests` pass and the time is recorded.

## 10. F225 Same-code currencies

- [x] 10.1 Add a test in `ExchangeSelectionTests.swift`: a pair built from `Currency(code: "USD")` and `Currency(code: "EUR")` selects for `.usd` and `.eur` money; `Currency(code: "EUR", minorUnits: 3)` still throws, so mixed precision cannot be built. This test passes today because of the pinned catalog (foundation F3). No red is expected; record that.
- [x] 10.2 No code change. State in the design and evidence that the catalog removed the cause.

## 11. F214 Allowed source

- [x] 11.1 Add tests in `ExchangeSelectionTests.swift`: with allowed source "ECB", a "Manual" override is not selected and returns no rate; a manual override whose source is "ECB" is selected; the policy is built with `allowedSource:`. Red: compile failure for the new name; record the behavior with the old name as well (the manual "Manual" override is excluded, which the rename keeps).
- [x] 11.2 Rename `preferredSource` to `allowedSource` in `ExchangeSelectionPolicy` and the filter. Align the wording in `docs/remaining-financial-calculations.md` and `docs/currency-rate-source-research.md` to "restrict source". Check: focused `ExchangeSelectionTests` pass.

## 12. F668 Direct quote precedence

- [x] 12.1 Add tests in `ExchangeSelectionTests.swift`: EUR to USD 1.10 and USD to EUR 0.9091 on the same date, converting EUR to USD, select the direct quote and do not throw; a newer inverted quote beats an older direct quote; two direct quotes 0.8 and 0.9 on one date still throw `conflict`; two inverted quotes that disagree still throw. Red: the first throws `conflict`.
- [x] 12.2 Add orientation to the precedence and to the conflict group in `ExchangeSelection`. Check: focused `ExchangeSelectionTests` and `CommonFinancialBoundaryTests` pass. Update the selection paragraph in `docs/remaining-financial-calculations.md`.

## 13. F215 Same-day direct and inverse (uncertain)

- [x] 13.1 Add the test from the failure scenario in `ExchangeSelectionTests.swift`: USD to EUR 0.92 and EUR to USD 1.087 on the cutoff, converting USD to EUR, select 0.92 exactly. Add a case for two same-source, same-date direct quotes with different `observedAt` and rates, which must still throw `conflict`. Run it on the unchanged code and record whether the first case is red.
- [x] 13.2 If the first case is red, the fix of task 12.2 covers it. Record the result in evidence.md. Do not add an `observedAt` tie-break; the design keeps the conflict.

## 14. F230 Rates order

- [x] 14.1 Add tests in `FinancialCalculationContextTests.swift`: contexts built with the same rates in opposite order are equal and hash equal; `PlanningEngineCapture.merge` of such contexts succeeds. Red: the contexts are unequal and merge throws `conflict`.
- [x] 14.2 Sort rates by observation ID string in `FinancialCalculationContext.init`. Check: focused `FinancialCalculationContextTests` and `CommonFinancialBoundaryTests` pass.

## 15. F227 Captured field order

- [x] 15.1 Add tests in `FinancialCalculationContextTests.swift`: a record with fields b and a, captured once and captured twice, gives equal contexts with fields in the order a, b; `merge(a, b)` equals `merge(b, a)`. Red: the single capture keeps b, a.
- [x] 15.2 Sort each input's values by field name in `FinancialCalculationContext.init`. Check: focused `FinancialCalculationContextTests`, `CommonFinancialBoundaryTests` and `CapitalGrowth` tests pass.

## 16. F224 Ledger authority in engine reads

- [x] 16.1 Add tests in `FinancialEngineReadContractTests.swift`: a funding read replaces supplied accounts, units, events and balances with the ledger values and keeps supplied targets and allocations; a forecast read replaces supplied units, events and starting balances and keeps supplied obligations, assumptions and rates. These pass today; they are the missing evidence. No red is expected; record that.
- [x] 16.2 Accepted contract, no code change: a supplied value for a ledger-owned collection is ignored, not rejected. Existing tests (`FinancialEngineReadTests.fundingAdapterDerivesCashFromLedgerInsteadOfCallerBalance`, `FinancialForecastIntegrationTests`) pass a caller balance on purpose and expect the ledger value, so a throw would reverse them. Add a paragraph to `docs/financial-engines.md` that states which collections the ledger replaces. Deferred to the Planning area: split the record types so ledger-owned fields are not part of the caller type; name it in the handoff.

## 17. F239 Capture space check

- [x] 17.1 Add tests in `FinancialCalculationContextTests.swift`: `FinancialInputCapture.record` with a reference of space A and metadata of space B throws `scopeMismatch`; a matching space and a trashed record still capture. Red: compile failure for `try` on a non-throwing call; record the old behavior (the mismatch is accepted by the context when the reference space equals the basis).
- [x] 17.2 Make `record` throw and add `try` at the 46 call sites in the 14 files that `rg "FinancialInputCapture.record"` lists. Check: `swift build --build-tests` passes and focused `FinancialCalculationContextTests` pass. Update the capture sentence in `docs/remaining-financial-calculations.md` if it names the old rule.

## 18. F240 Stale result projection (uncertain)

- [x] 18.1 Add tests in `FinancialEngineReadContractTests.swift`: a result computed on store generation 5 projected with a current basis of generation 7 throws `conflict`; a current result projects to the same `.exact` value as before; a partial result still projects to `.missing`. Run the first case against the unchanged API and record that the method accepts no basis and returns a value for the stale result.
- [x] 18.2 Change `inputValue(name:)` to `inputValue(name:currentReadBasis:)` and call `requireCurrent`. Update the four test call sites and the projection paragraph in `docs/calculation-foundation.md`. Check: focused `FinancialSnapshotIntegrationTests`, `ManualTaxCalculationTests`, `LifeWorkTests` pass.

## 19. F228 Planning validation cost

- [x] 19.1 Add tests in `FinancialEngineReadContractTests.swift` with `.timeLimit(.minutes(1))`: a ledger with 300 obligations, 2,000 components and 1,000 active coverage links validates and returns one calendar item per obligation; a differential check compares 30 items with items from direct `ObligationCalendar.status` calls. Record the run time on the unchanged code. Red: slow rather than wrong; if the measured time is below one second, record that the test is an equivalence guard only.
- [x] 19.2 Group coverage by component in `CoverageValidation.validateActualCoverage` (`Planning/Obligations.swift`). In `validatePlanning`, check available amounts once, group coverage by obligation and current component, and pass each obligation only its coverage and components. In `PlanningReadValidation.effects`, build obligation and movement dictionaries once. Check: focused `FinancialEngineReadContractTests`, the planning obligation tests and `FinancialForecastIntegrationTests` pass and the time is recorded.
- [x] 19.3 Pin that the available-amount sign check now runs without obligations: `EventComponent` rejects non-positive amounts at construction, so a ledger with no obligations never throws there. Test `aLedgerComponentIsNeverNegativeSoPlanningValidationNeedsNoObligation` passes on the first run; it is the missing evidence.

## 20. F236 Mixed-sign coverage components (uncertain, rejected by design)

- [x] 20.1 Add tests in `FinancialEngineReadContractTests.swift`: an active coverage link on a component with movements -40 and +40 for a payable obligation fails with `invalidValue("coverage actual direction")`; an outflow component for a payable obligation and an inflow component for a receivable obligation are accepted. The failure reproduces today and the fail-closed rule is kept on purpose, so the first case passes without a code change. Record it as rejected by design, with `ForecastTransferCoverageTests.ownAccountTransferCannotSettleAPayableObligation` as the only precedent in the repository. No product-decision text allows a mixed-sign component to back coverage; the open question for the Planning area is whether a debt-owned obligation may be covered by a balanced debt principal component.
- [x] 20.2 Add the rule and the open question to the coverage paragraph of `docs/financial-engines.md`. Check: focused `FinancialEngineReadContractTests` pass.

## 21. F226 Exchange selection boundaries

- [x] 21.1 Complete the parameterized cases in `ExchangeSelectionTests.swift` (the file starts in task 9.1 with the first baseline cases): age exactly at the limit is eligible and one day older is not; a future-dated observation is rejected; a manual override beats a newer automatic quote and does not when manual preference is off; equal quotes select the lower observation ID; inverse selection gives the exact reciprocal; unequal same-orientation quotes conflict. Mutation check: change `<=` to `<` in the age test and `preferManual` ordering locally and confirm the tests fail, then restore the code.
- [x] 21.2 Fix any defect these tests expose, with a failing test first. Check: focused `ExchangeSelectionTests` pass.

## 22. Closeout

- [ ] 22.1 If new test files were added, regenerate the Xcode project with `xcodegen generate` and run `python3 tools/verify-project.py`.
- [ ] 22.2 Run the full tests: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`; all pass.
- [ ] 22.3 Format changed Swift files with `xcrun swift-format format -i <files>` and run `./tools/lint.sh`; it passes.
- [ ] 22.4 Run `./tools/openspec.sh validate fix-review-calculation --strict --no-interactive`; it passes. Fill evidence.md for every issue.
