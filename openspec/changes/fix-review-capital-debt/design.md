# Design

## Context

Source: the verified review of the capital-debt area (42 issues, ids F... and G-capital-debt-N). Sources: `docs/remaining-financial-calculations.md` sections "Cards, debts and deposits" and "Resource limits", `docs/data-model.md`, and `capital-life-models`. When a document did not settle a rule, this design chooses the conservative option (fail closed or report a gap, never invent money) and says so.

## Goals / Non-Goals

Fix every confirmed issue at its root cause with the smallest change. Do not add features beyond the rules below. No migration or compatibility path (pre-release policy); breaking contract changes are listed in the proposal.

## Public test boundaries

- Debt groups: `DebtEngine.evaluate` and `evaluatePortfolio` (tests in `DebtCalculationTests`, `DebtBalancedSettlementTests`, new `DebtAccrualTests`).
- Payoff groups: `DebtPayoffEngine.evaluate` and its outcome (tests in `DebtPayoffCalculationTests`, new payoff files).
- Deposit groups: `DepositEngine.evaluate` and `DepositPolicy` / `DepositCalculationInput` initializers.
- Installment groups: `InstallmentEngine.schedule`, `amortization`, `InstallmentAgreement.validatePrincipal`, `StatementBasis` initializer.
- Time-bounded tests use the Swift Testing `.timeLimit` trait. Record measured before and after times in `evidence.md`; if a performance test cannot be observed red, say so and do not claim a red result.

## Decisions

1. Accrual (F311). `DebtCalculationState` reuses `DebtAccrual.interest` instead of its own `accrued`. That function already returns zero for zero principal, interest-free policy and empty intervals, so one implementation serves both paths.
2. Dated fees (G-capital-debt-2). Add `fees: [DatedDebtFee]` to `DebtCalculationRecords` (date plus `Money`; nonnegative, debt currency, entry precision, date not before opening). `position` consumes fees dated up to each boundary before that boundary's settlements. Fee dates are not boundaries: fees earn no interest, so applying them at the next boundary is equivalent and 30/360 segments stay unsplit. The payoff timeline merges recorded fees dated after the cutoff with `feesByDate` (scenario assumptions). Rejected alternative: narrow the spec to initial-only fees, because the spec says fees derive from dated records.
3. Credit semantic (F309, F310, one change). Choose clamping, not netting. After each date's settlements, `position` clamps principal, interest and fees at zero and adds each excess to `overpayment`. Netting prepaid interest against later accrual is a product rule that nothing states; credit stays visible and separate, as for principal. This removes the negative-versus-nonnegative cap comparison (F309) and lets `DebtPayoffState` take `credits = overpayment` (F310). An equivalence test compares engine and payoff on overpaid interest.
4. Trashed settlements (F295). Keep the debt identity check, skip the rest for records without financial effect.
5. Inactive and not-open results (F294, F288, G-capital-debt-4). `DebtEngine.evaluate` runs scope checks, then returns the inactive result before record validation. `opened > cutoff` returns `value nil` with the gap `debt not yet open: <uuid>`; only the 36600-day limit throws. Gaps read `inactive debt: <uuid>` and `inactive deposit: <uuid>`. The deposit engine does the same: scope checks, inactive check, then state construction. Gaps keep the identity so the set-based deduplication in `FinancialCalculationResult` keeps one gap per record.
6. Foreign portions (F290). The settlement total is converted once. Portions are the largest-remainder allocation of that rounded total (ties: principal, interest, fees). Largest remainder agrees with per-portion half-even rounding whenever those already add up, so valid inputs stay valid except exact half ties. One helper serves `DebtSettlementAmounts` and `validateActual`.
7. Captured inputs (F315). Capture `.date`, `.money`, `.label` values on the debt, settlement, term and event records through the existing `CalculationInputValue` cases, including opening date, settlement date, actual parts, policy, day count, initial fees, fee charges and movements used for caps.
8. Payoff request validation (F296, G-capital-debt-3). Validate in `DebtPayoffEngine.evaluate` before building state: fee dates in `(cutoff, last request date]`, budget keys within request dates, loans owed, active and open. Failure throws (fail closed) with the debt identity in the message. Rejected alternative: silently excluding a loan, which would hide its debt.
9. Quantization boundary for payoff (F726). The docs allow rationals until an explicit boundary. The boundary is a posting: when a positive payment is applied to a loan, accrued interest is rounded half-even to the currency minor unit first. Dates without payment never round, which keeps the existing sub-minor-interest scenario. Principal after payment is then a decimal, so denominators stop compounding. Rejected: rounding at every request date (breaks the zero-effect-date rule); a size cap only (does not make long plans usable).
10. Segment accrual (F308). Per loan keep `segmentStart` and the amount already added for the open segment. At each date add `interest(segmentStart, date) - alreadyAdded`; reset `segmentStart` after a payment or an accepted settlement on that loan. Rate changes split inside `DebtAccrual`. This is the same segmentation as `DebtEngine`, so the two agree.
11. Avalanche (F300). `rate` returns zero for interest-free loans.
12. Budget and accepted payments (F299, uncertain). Test first. The docs do not say whether a budget includes accepted payments. Conservative choice: it does, so proposals plus accepted cash never exceed the budget. Applies on request dates only; accepted payments on other dates have no budget.
13. Negative amortization (F312, F297). Per loan keep a snapshot of principal plus interest after proposed payments at the previous request date (initially at the cutoff) and the accepted-settlement reduction since then. Flag when value after payments plus the reduction exceeds the snapshot. Fees are outside the comparison, so fee postings and non-request dates cannot change it.
14. Early stop (G-capital-debt-1). Track whether the loop broke; append the horizon gap only when it did not. Gap texts stay the same. The outcome reports state as of the stop date; docs say so.
15. Statements (G-capital-debt-7). Add entry-precision checks and `minimum <= max(-balance, 0)`. The docs state the debt formula; a minimum above the debt has no meaning. Conservative: fail closed.
16. Deposit flags (F292, F732, F293). Store the computed early flag. Add `cashFlows.count <= 4096` to `DepositCalculationInput` and group flows by date once. Reject a fee above balance plus net accrued interest with `outOfRange`.
17. Partial withdrawals (F304, uncertain). Test first. The docs speak of prohibited early close only. Conservative choice: `.prohibited` also rejects a negative flow before maturity under the term in force; fee and replacement terms stay close-only (a per-withdrawal fee would invent a rule).
18. Capitalization quantization (F725). The credited net interest is rounded half-even to the minor unit at each capitalization boundary; the remainder stays in the exact accrued carry. Gross interest and tax stay exact. Terminal value keeps total net interest.
19. Capitalization policy (F711, G-capital-debt-9). The policy for a boundary is the term containing the day before the boundary, which is the term containing the segment start. Both passes use it. The grid anchor is the opening date (documented, pinned by a test); the review found no rule for term-start anchoring.
20. 30U/360 (G-capital-debt-10). Reject at `DepositPolicy` creation: 30U/360 with daily, weekly or interval capitalization. Rejected: summing day counts over sub-monthly pieces, which the docs forbid; and a cumulative-difference day count, which changes the convention.
21. Received interest (G-capital-debt-8). Add `validateReceivedInterest(_ events:)` next to the existing pattern of `validatePrincipal`; the field stays out of scenario accrual (spec: estimates do not record received interest). Rejected: removing the field, because the data model lists the link.
22. Annuity (F307, F727). Quantize each product of the power to 60 fractional digits and reject rate scale above 12. Every factor is at least 1, so each rounding adds relative error at most 5e-61; at most about 24 products for 4096 periods; the denominator `(1+i)^n - 1 >= n*i >= 1e-12` bounds the amplification. Relative payment error stays below 1e-40. The payment is then rounded to the minor unit; the final payment still settles the exact remainder, so conservation holds even when a pathological tie rounds differently. Document the bound.
23. Installments (G-capital-debt-6, F302). `InstallmentLine` carries `interest` and `fees`; `schedule` takes `interest:` and `fees:` arrays. Reject a purchase when the floor equal share is below one minor unit. Check charge precision. This is a breaking API change with no shim.
24. Ownership (F301). `validatePrincipal` requires `terms.owner == .installment(ref to this agreement)`. Cross-agreement duplicates stay with a caller that sees all agreements.
25. Costs (G-capital-debt-5, F316). Pre-group accepted settlements and fee dates by date per loan, and build a component dictionary per input once. Behavior must not change.

## Risks / Trade-offs

- Decisions 3, 9, 12, 17 and 18 choose a product rule. Each is documented in `docs/remaining-financial-calculations.md` so a later product decision can replace it in one place.
- Existing hand-computed expectations change in the sub-minor digits (payoff, quarterly capitalization). Recompute them by hand; never weaken an assertion.
- Time-limit tests can be machine dependent; keep limits generous and record measured times.
