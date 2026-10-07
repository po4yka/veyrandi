# Tasks

## 1. Debt accrual across rate terms is pinned (F794)

- [x] 1.1 Failing test, issue F794: Add `DebtAccrualTests`: a two-term debt with a mid-period rate change and hand-computed interest; a gap between terms throws missing rate interval; overlapping terms throw `overlapping debt terms`; a noncash waiver above prepaid interest is rejected. Tests-only: all pass at once, so record green and state that red is not applicable. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtAccrualTests'`; record red or the stated reason in `evidence.md`.

## 2. Dated debt fee charges (G-capital-debt-2)

- [x] 2.1 Failing test, issue G-capital-debt-2: Add tests: a fee charged on day 10 then waived on day 20 gives fees zero and waived 25; a payment of fees on the charge day charges first; a fee dated before opening throws. Red: waiver throws `noncash debt settlement`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 2.2 Fix, issue G-capital-debt-2: Add `DatedDebtFee` and `DebtCalculationRecords.fees`; validate them; apply fees dated up to each boundary before that boundary's settlements in `DebtCalculationState.position` without adding boundaries; capture them (see 7). Verify: the same filter is green; record green in `evidence.md`.

## 3. Zero principal after the last term (F311)

- [x] 3.1 Failing test, issue F311: Add tests: a repaid `datedTerms` loan evaluated after its last term ended, and a zero-principal debt with no terms at a later cutoff, both return zero interest; the same debt inside `evaluatePortfolio` does not throw. Red: `missing rate interval`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 3.2 Fix, issue F311: Make `DebtCalculationState` use `DebtAccrual.interest` and delete its private `accrued`. Verify: the same filter is green; record green in `evidence.md`.

## 4. Noncash cap against prepaid interest and fees (F309)

- [x] 4.1 Failing test, issue F309: Add a test: a payment with interest 15 against interest owed 10, then a principal-only write-off, is accepted and interest is zero (see decision 3). Red: `noncash debt settlement`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 4.2 Fix, issue F309: Clamp principal, interest and fees at zero after each date's settlements and add each excess to `overpayment` (shared with 16). Update `overpayment` doc comment. Verify: the same filter is green; record green in `evidence.md`.

## 5. Trashed settlements are validated (F295)

- [x] 5.1 Failing test, issue F295: Add a test: a trashed settlement dated before opening, and one in a foreign currency, do not fail `evaluate` or `evaluatePortfolio`; a trashed settlement from another space still fails. Red: `dated debt settlement`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 5.2 Fix, issue F295: In `DebtCalculationValidation.validate` keep the debt identity check, skip records without financial effect, then check date and currency. Verify: the same filter is green; record green in `evidence.md`.

## 6. Foreign multi-portion payment rounding order (F290)

- [x] 6.1 Failing test, issue F290: Add a test: USD 1.00 per principal, interest and fee portion at rate 0.333 with settlement EUR 0.34, 0.33, 0.33 is accepted; another split of the same EUR 1.00 total throws converted coverage; portions 0.333 and 0.667 stay accepted as 0.33 and 0.67. Red: the first case throws. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtBalancedSettlementTests'`; record red or the stated reason in `evidence.md`.
- [x] 6.2 Fix, issue F290: Add one largest-remainder allocation helper (ties principal, interest, fees) used by `DebtSettlementAmounts` and `validateActual`. Verify: the same filter is green; record green in `evidence.md`.

## 7. Captured debt inputs omit values (F315)

- [x] 7.1 Failing test, issue F315: Add a test: two inputs differing only in opening date, settlement date, policy, day count, initial fees, fee charges or actual parts produce different `context.inputs`. Replace nothing else. Red: equal inputs. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 7.2 Fix, issue F315: Capture the values through `CalculationInputValue` in `DebtEngine.evaluate` and `CapitalArithmetic.inputs`; the assertion `inputs.count == 7` in the existing test is replaced in group 42. Verify: the same filter is green; record green in `evidence.md`.

## 8. Debt or deposit opened after the cutoff (F288)

- [x] 8.1 Failing test, issue F288: Add tests: a debt and a deposit that open after the cutoff return `value == nil` and a `not yet open` gap with the identity; the portfolio keeps the other debts; an elapsed-day overflow still throws. Red: `debt horizon` throw. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests|DepositCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 8.2 Fix, issue F288: Return the gap result in `DebtEngine.evaluate` and `DepositEngine.evaluate`; keep the throw for the 36600-day limit only. Verify: the same filter is green; record green in `evidence.md`.

## 9. Inactive record validated before its inactive result (F294)

- [x] 9.1 Failing test, issue F294: Add tests: a trashed debt with a settlement that links to a missing event inside `evaluatePortfolio` does not fail the portfolio; a trashed deposit with overlapping terms returns the inactive gap; scope errors still throw. Red: `missing reference`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests|DepositCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 9.2 Fix, issue F294: Split `DebtCalculationValidation` into scope checks and record checks; run record checks after the inactive return. Check the deposit agreement state before `DepositCalculationState` construction, after scope checks. Verify: the same filter is green; record green in `evidence.md`.

## 10. Payoff timeline cost is quadratic (G-capital-debt-5)

- [x] 10.1 Failing test, issue G-capital-debt-5 (not red: 11.7 s before, under the 1 minute limit): Measure first: build a loan with 3000 accepted future settlements and 4096 request dates; add the test with `.timeLimit` and an equality check against the outcome of a small equivalent. Record the measured time before the change; if it is already fast, record that, keep the equivalence test and do not claim red. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffScaleTests'`; record red or the stated reason in `evidence.md`.
- [x] 10.2 Fix, issue G-capital-debt-5: Pre-group accepted settlements and fee dates by date per loan once when `DebtPayoffState` is created; use the groups in `timeline`, `hasFutureSettlement` and `applyAcceptedSettlements`. Verify: the same filter is green; record green in `evidence.md`.

## 11. Payoff drops fee dates and budgets silently (F296)

- [x] 11.1 Failing test, issue F296: Add tests: a fee on or before the cutoff, a fee after the last request date, and a budget keyed outside `request.dates` each throw. Red: accepted silently. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffValidationTests'`; record red or the stated reason in `evidence.md`.
- [x] 11.2 Fix, issue F296: Validate fee dates and budget keys in `DebtPayoffEngine.evaluate` before building the state (decision 8). Verify: the same filter is green; record green in `evidence.md`.

## 12. 30/360 interest changes with zero-effect dates (F308)

- [x] 12.1 Failing test, issue F308: Add tests for thirty360ISDA (Jan 15 to Feb 28, zero-effect date Jan 31) and thirtyU360 (Jan 1 to Apr 30, date Mar 31): interest with and without the date is equal and equals the whole-interval value. Add one test where a payment on the middle date splits the segment. Red: 1 day of interest. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 12.2 Fix, issue F308: Replace per-date `accrue(from:to:)` with segment accrual from a per-loan segment start (decision 10); reset after a payment or accepted settlement; merge recorded and scenario fees on their dates. Verify: the same filter is green; record green in `evidence.md`.

## 13. Payoff exact rationals grow with every date (F726)

- [x] 13.1 Failing test, issue F726: Add tests: 200000 at 0.065 annual, ACT/365, monthly payment dates for 120 and 360 dates complete under `.timeLimit(.minutes(1))`; every payment interest is a whole minor unit; the existing zero-effect scenario keeps interest exactly 0.01. Record the measured time. Red: no result in the limit. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffScaleTests'`; record red or the stated reason in `evidence.md`.
- [x] 13.2 Fix, issue F726: In `pay`, round `interests[index]` half-even to the currency minor unit before allocation when the amount is positive (decision 9). Recompute any hand-computed expectation that changes in sub-minor digits. Verify: the same filter is green; record green in `evidence.md`.

## 14. Avalanche uses nominal rates of interest-free loans (F300)

- [x] 14.1 Failing test, issue F300: Add a test: an interest-free loan with terms 0.30 and an interest-bearing loan at 0.10; extra payment goes to the interest-bearing loan. Red: wrong order. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 14.2 Fix, issue F300: Return zero from `rate` when `accrualPolicy == .interestFree`. Verify: the same filter is green; record green in `evidence.md`.

## 15. Misleading error for a trashed loan in payoff (G-capital-debt-3)

- [x] 15.1 Failing test, issue G-capital-debt-3: Add tests: a trashed loan and a loan opened after the cutoff each throw `invalidValue` that contains the debt identity. Red: `missing reference`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffValidationTests'`; record red or the stated reason in `evidence.md`.
- [x] 15.2 Fix, issue G-capital-debt-3: Check in `DebtPayoffEngine.evaluate` (decision 8); remove the unreachable `payoff debt` throw in the state initializer. Verify: the same filter is green; record green in `evidence.md`.

## 16. Position and payoff disagree on overpaid interest (F310)

- [x] 16.1 Failing test, issue F310 (not reproduced after the F309 fix: the clamp already removed the negative interest): Add an equivalence test: a loan whose payment overpaid interest by 5 gives `DebtPayoffOutcome.credits == position.overpayment` and payoff charges full later interest; `position.interest` and `position.fees` are never negative. Red: credits and interest differ. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 16.2 Fix, issue F310: Set payoff `credits` from `position.overpayment` only; drop the `positive(-interest)` and `positive(-fees)` terms and the unused netting paths; clamp is done in 4. Verify: the same filter is green; record green in `evidence.md`.

## 17. Payoff failure and ordering branches have no tests (F826)

- [x] 17.1 Failing test, issue F826: Add tests for: both `DebtPaymentOrder` values with a partial payment; `missing payoff budget`; `payoff horizon exhausted`; missing FX gap; receivable rejection; incomplete and duplicate priority; noncash waiver above the owed amount; credits. Tests-only: green at once, so record that red is not applicable. Assert exact gaps in 20. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffBranchTests'`; record red or the stated reason in `evidence.md`.

## 18. Negative amortization compares totals across fees and accepted settlements (F312)

- [x] 18.1 Failing test, issue F312: Add tests: a same-date fee does not create the flag; an accepted waiver does not hide growth; payments below accrued interest set the flag. Red: flag wrong in the first two. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 18.2 Fix, issue F312: Implement decision 13: snapshot principal plus interest after payments, add back accepted reductions, ignore fees. Verify: the same filter is green; record green in `evidence.md`.

## 19. Negative amortization depends on non-request dates (F297)

- [x] 19.1 Failing test, issue F297: Add a test: the flag for the same plan is equal with and without an intermediate accepted-settlement date or fee date. Red: differs. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`. (already fixed by d506861 (F312): green at once)
- [x] 19.2 Fix, issue F297: Share the 18 implementation: the snapshot moves only at request dates. Verify: the same filter is green; record green in `evidence.md`. (no code change, F312 snapshot moves only at request dates)

## 20. Early stop adds a misleading horizon gap (G-capital-debt-1)

- [x] 20.1 Failing test, issue G-capital-debt-1: Add tests with exact gap arrays: a missing budget stop gives only `missing payoff budget`; an infeasible stop gives only `infeasible minimum payments`; a full run with balance left gives `payoff horizon exhausted`. Red: extra horizon gap. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffBranchTests'`; record red or the stated reason in `evidence.md`.
- [x] 20.2 Fix, issue G-capital-debt-1: Track whether the loop stopped early and append the horizon gap only after a full run (decision 14). Verify: the same filter is green; record green in `evidence.md`.

## 21. Accepted payments do not consume the budget (uncertain) (F299)

- [x] 21.1 Failing test, issue F299: Write the test first: budget 100, accepted payment 60 due on a request date, minimum 30; total accepted plus proposed cash must not exceed 100, and an accepted payment above the budget reports `infeasible minimum payments`. If it does not reproduce, record that and stop. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPayoffCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 21.2 Fix, issue F299: Return the accepted cash from `applyAcceptedSettlements` and subtract it, times the captured multiplier, from the date budget (decision 12). Verify: the same filter is green; record green in `evidence.md`.

## 22. Inactive gap does not name the record (G-capital-debt-4)

- [x] 22.1 Failing test, issue G-capital-debt-4: Add tests: two trashed debts and two trashed deposits give four distinct gaps that contain their identities. Red: one anonymous gap each. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests|DepositCalculationTests'`; record red or the stated reason in `evidence.md`. (already fixed by 2daef25 (F294); debt portfolio test existed, deposit test added)
- [x] 22.2 Fix, issue G-capital-debt-4: Build the gap text with the identity in `DebtEngine`, `DebtPortfolioEngine` and `DepositEngine` (decision 5). Verify: the same filter is green; record green in `evidence.md`. (no code change, gaps read inactive debt/deposit: <uuid>)

## 23. Quadratic scans in portfolio actual-cap validation (F316)

- [x] 23.1 Failing test, issue F316: Measure first: a portfolio input with 2000 events and 2000 actual parts; add the equivalence test (same errors and positions as before) with `.timeLimit`. Record the measured time; do not claim red when it is not observed. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtPortfolioScaleTests'`; record red or the stated reason in `evidence.md`. (not red: 14.4 s before, under the 1 minute limit)
- [x] 23.2 Fix, issue F316: Build the component and event dictionaries per input once in `DebtPortfolioValidation` and `DebtCalculationValidation.validatePart`. Verify: the same filter is green; record green in `evidence.md`.

## 24. Statement and installment validation paths have no tests (F824)

- [x] 24.1 Failing test, issue F824: Add tests: `StatementBasis` and `CardStatement` due date before period end, currency mismatch, negative minimum, foreign-space references; `InstallmentEngine.schedule` unordered and duplicate dates, charge currency and count mismatch; amortization fee currency and length. Tests-only: green at once; record that red is not applicable. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'StatementValidationTests|InstallmentValidationTests'`; record red or the stated reason in `evidence.md`. (tests-only, green at once)

## 25. Statement minimum is not related to the balance (G-capital-debt-7)

- [x] 25.1 Failing test, issue G-capital-debt-7: Add tests: balance -50 with minimum 60 throws; balance -50 with minimum 50 passes; balance +10 with minimum 1 throws; a minimum with extra decimal places throws. Red: all accepted. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'StatementValidationTests'`; record red or the stated reason in `evidence.md`.
- [x] 25.2 Fix, issue G-capital-debt-7: Add the entry-precision and `max(-balance, 0)` checks to `StatementBasis` (decision 15). Verify: the same filter is green; record green in `evidence.md`.

## 26. Deposit early-close flag is the request flag (F292)

- [x] 26.1 Failing test, issue F292: Add a test: `closeEarly` with a cutoff at or after maturity reports `earlyClose == false` and fee zero. Red: true. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 26.2 Fix, issue F292: Store the computed early value in `DepositCalculationState.earlyClose`. Verify: the same filter is green; record green in `evidence.md`.

## 27. Deposit early withdrawal, withdrawals and capitalization are untested (F796)

- [x] 27.1 Failing test, issue F796: Add hand-computed tests: early fee (terminal minus fee, with an assertion on terminal in the replacement test); prohibited early close throws `invalidState`; withdrawal above the balance throws; rate change in the middle; missing rate interval; weekly and yearly capitalization; monthly day-31 clamp. Daily capitalization expectations are written in 30. Tests-only for existing behavior: green at once; record that red is not applicable. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`. (tests-only, green at once)

## 28. Deposit cash flows are unbounded (F732)

- [x] 28.1 Failing test, issue F732: Add tests: 4097 cash flows are rejected with `outOfRange`; a grouped result for 4096 flows equals the sum of its flows. Red: accepted. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [x] 28.2 Fix, issue F732: Add the count limit to `DepositCalculationInput`; group flows by date once in `evaluate`. Verify: the same filter is green; record green in `evidence.md`.

## 29. Partial withdrawals ignore the prohibition (uncertain) (F304)

- [x] 29.1 Failing test, issue F304: Write the test first: a prohibited term in force and a withdrawal of 100 before maturity. If evaluation already fails, record that and stop; otherwise it reproduces. Add a test that a withdrawal at maturity and a withdrawal under `.allowed` or `.fee` stay valid. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [x] 29.2 Fix, issue F304: Reject a negative flow dated before maturity under a prohibited term with `invalidState` (decision 17). Verify: the same filter is green; record green in `evidence.md`.

## 30. Daily capitalization grows exact digits (F725)

- [x] 30.1 Failing test, issue F725: Add hand-computed tests: 1000 USD, 0.0525, ACT/365, 13 percent tax, compound daily for 90 days (completes within the limit; each credited amount is a whole minor unit), and for 730 days (no `rational representation` failure). Update the expected values of the quarterly 30E/360 test by hand under the rounding rule. Red: timeout and failure. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests|DepositCalculationTests'`; record red or the stated reason in `evidence.md`.
- [x] 30.2 Fix, issue F725: Round the credited net interest half-even to the currency minor unit at each capitalization boundary and carry the remainder exactly (decision 18). Verify: the same filter is green; record green in `evidence.md`.

## 31. Capitalization decision disagrees with the boundary pass (F711)

- [x] 31.1 Failing test, issue F711: Add tests: a simple term ending on 03-14 and a monthly compound term from 03-15 (no capitalization on 03-15); the reverse order (capitalizes under the compound term only); both orders on the same dates. Red: one order disagrees. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [x] 31.2 Fix, issue F711: Use the term containing the day before the boundary in `boundaryDates` and the segment-start term in `evaluate` (decision 19). Verify: the same filter is green; record green in `evidence.md`.

## 32. Early-close fee can make the terminal value negative (F293)

- [x] 32.1 Failing test, issue F293: Add a test: principal 100 with fee 150 throws `outOfRange`; fee equal to the value gives zero. Red: negative terminal. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [x] 32.2 Fix, issue F293: Check the fee against balance plus net accrued interest in `DepositCalculationState.evaluate` (decision 16). Verify: the same filter is green; record green in `evidence.md`.

## 33. 30U/360 with sub-monthly capitalization (G-capital-debt-10)

- [ ] 33.1 Failing test, issue G-capital-debt-10: Add tests: `DepositPolicy` with `.daily`, `.weekly` or `.interval` and `.thirtyU360` throws; monthly and yearly with `.thirtyU360` and every schedule with other day counts are valid. Red: accepted. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [ ] 33.2 Fix, issue G-capital-debt-10: Reject the combination in `DepositPolicy.init` (decision 20). Verify: the same filter is green; record green in `evidence.md`.

## 34. Capitalization anchor is undocumented (uncertain) (G-capital-debt-9)

- [ ] 34.1 Failing test, issue G-capital-debt-9: Write the test first: a simple term followed by a monthly compound term; capitalization dates are counted from the deposit opening date. The test pins current behavior; if it fails, the anchor is not the opening date and the design must be revisited before any code change. Tests-only: no code change is planned. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.

## 35. Received-interest links are unvalidated (G-capital-debt-8)

- [ ] 35.1 Failing test, issue G-capital-debt-8: Add tests: `validateReceivedInterest` accepts an active interest component, and rejects a principal component, a trashed component and a missing component. Red: the method does not exist (compile failure counts as red). Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DepositScenarioTests'`; record red or the stated reason in `evidence.md`.
- [ ] 35.2 Fix, issue G-capital-debt-8: Add `DepositAgreement.validateReceivedInterest(_:)` (decision 21). Verify: the same filter is green; record green in `evidence.md`.

## 36. Installment amortization edge cases are untested (F844)

- [ ] 36.1 Failing test, issue F844: Add tests: fees with a length mismatch; JPY (0 decimals) and KWD (3 decimals); one period; a negative-amortization rate case; unsorted and duplicate dates. Hand-computed. Tests-only for existing behavior: green at once; record that red is not applicable. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'AmortizationTests'`; record red or the stated reason in `evidence.md`.

## 37. Annuity exponent as exact rational: long terms (F307)

- [ ] 37.1 Failing test, issue F307: Add tests with `.timeLimit`: 250000 over 360 periods at period rates 0.004167, 0.00416667 and 0.004166666667 return the independently computed regular payments (compute with high-precision decimal arithmetic outside the project and record the source in `evidence.md`); a 13-decimal rate throws `outOfRange`. Red: timeout or `rational representation`. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'AmortizationTests'`; record red or the stated reason in `evidence.md`.
- [ ] 37.2 Fix, issue F307: Implement decision 22 in `InstallmentEngine.annuity`. Verify: the same filter is green; record green in `evidence.md`.

## 38. Annuity exponent as exact rational: ordinary terms (F727)

- [ ] 38.1 Failing test, issue F727: Add a test: 360 periods at 0.0042 completes in the limit, conserves principal (sum of principal portions equals the principal) and ends with remaining principal zero; 480 periods at 0.0041666667 completes. Red: timeout. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'AmortizationTests'`; record red or the stated reason in `evidence.md`.
- [ ] 38.2 Fix, issue F727: Same change as 37; this task only runs the issue's own checks green. Verify: the same filter is green; record green in `evidence.md`.

## 39. Installment schedule merges interest and fees (G-capital-debt-6)

- [ ] 39.1 Failing test, issue G-capital-debt-6: Update the schedule tests: a line has `interest` and `fees` and `total` is principal plus both; mismatched array lengths throw; the spec scenario 100 over three dates stays 33.33, 33.33, 33.34. Red: compile failure. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'InstallmentValidationTests|CapitalEngineTests'`; record red or the stated reason in `evidence.md`.
- [ ] 39.2 Fix, issue G-capital-debt-6: Replace `charges` with `interest` and `fees` in `InstallmentLine` and `schedule`; update every call site and test (breaking change). Verify: the same filter is green; record green in `evidence.md`.

## 40. Schedule emits zero-principal lines and skips precision checks (F302)

- [ ] 40.1 Failing test, issue F302: Add tests: 0.02 USD over three dates throws; an interest or fee with extra decimal places throws. Red: accepted. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'InstallmentValidationTests'`; record red or the stated reason in `evidence.md`.
- [ ] 40.2 Fix, issue F302: Reject a floor equal share below one minor unit and call `requireEntryPrecision` on interest and fees. Verify: the same filter is green; record green in `evidence.md`.

## 41. Installment obligations are not tied to the agreement (F301)

- [ ] 41.1 Failing test, issue F301: Update fixtures to build obligations with `.installment(owner)`; add negative tests for `.independent`, debt-owned and other-agreement-owned obligations; the existing positive reconciliation test uses owned obligations. Red: the negative tests pass validation. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'CapitalBoundaryTests'`; record red or the stated reason in `evidence.md`.
- [ ] 41.2 Fix, issue F301: Require `terms.owner == .installment(ScopedReference(spaceID: metadata.spaceID, id: id))` in `InstallmentAgreement.validatePrincipal`. Verify: the same filter is green; record green in `evidence.md`.

## 42. Debt tests assert only a generic error (F795)

- [ ] 42.1 Failing test, issue F795: Split `wrongActualDirectionAndGlobalCapFail` into two tests with exact errors: `outOfRange("global debt settlement cap")`, `invalidValue("debt settlement direction")`, and `missingReference("debt rate interval")` in `DebtAccrualTests`; replace the `inputs.count == 7` assertion with membership checks of the expected references. Tests-only: green at once; confirm each exact test fails when its check is removed (mutation by hand, then restore) and record that as the red evidence. Verify: `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'DebtCalculationTests'`; record red or the stated reason in `evidence.md`.

## 43. Documentation

- [ ] 43.1 Update `docs/remaining-financial-calculations.md` for debt rules: dated fee charges, clamped credit for principal, interest and fees, trashed and not-yet-open results naming the record, foreign multi-portion allocation (G-capital-debt-2, F309, F310, F294, F288, G-capital-debt-4, F290). Verify: text review and `git diff --check`.
- [ ] 43.2 Update the payoff text: interest posting quantization, segment accrual for non-additive day counts, budget including accepted payments, negative-amortization definition, early-stop state, request validation, recorded plus scenario fees (F726, F308, F299, F312, F297, G-capital-debt-1, F296, G-capital-debt-3). Verify: text review and `git diff --check`.
- [ ] 43.3 Update the deposit, installment and statement text and the resource-limits table: capitalization quantization, policy and anchor rule, 30U/360 restriction, partial-withdrawal prohibition, fee limit, 4096 cash flows, received-interest validation, annuity precision bound, separate installment interest and fees, installment ownership, statement minimum (F725, F711, G-capital-debt-9, G-capital-debt-10, F304, F293, F732, G-capital-debt-8, F307, F727, G-capital-debt-6, F301, G-capital-debt-7). Verify: text review and `git diff --check`. Documentation tasks need no production TDD; their behavior is covered by the groups above.

## 44. Completion

- [ ] 44.1 Run the full tests: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`; record the result in `evidence.md`.
- [ ] 44.2 Format changed Swift files with `xcrun swift-format format -i <files>`, then run `./tools/lint.sh`; record the result.
- [ ] 44.3 Run `./tools/openspec.sh validate fix-review-capital-debt --strict --no-interactive`; record the result. Confirm no `test.skip`, `.only`, placeholder test or weakened assertion remains in the changed files.
