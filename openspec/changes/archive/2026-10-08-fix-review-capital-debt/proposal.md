# Proposal

## Why

A verified review of the capital debt, payoff, deposit and installment code found 42 issues in the Core calculation engines. Several produce wrong or unusable results: payoff, daily-capitalized deposit and annuity calculations grow exact rationals until they take minutes or throw; debt positions leak negative interest and throw on zero principal; 30/360 interest changes with zero-effect dates; installment obligations are not tied to their agreement. Others are missing validation or missing tests. Repair every confirmed finding before native features depend on these engines. For the three uncertain findings, write the test first and change code only where the stated product rule needs it.

## What Changes

- Debt: dated fee charges, one credit semantic for overpaid principal, interest and fees, zero-principal accrual after the last term, trashed records ignored before validation, not-yet-open and inactive results that name the record, one rounding-order rule for foreign multi-portion payments, complete captured inputs.
- Payoff: validate fee dates, budget keys and inactive loans; quantize interest only when a payment posts; accrue 30/360 segments only between economic boundaries; avalanche ignores rates of interest-free loans; accepted cash payments consume the date budget; a defined negative-amortization signal; no misleading horizon gap after an early stop; linear-time date grouping.
- Deposit: report the applied early-close flag, cap cash flows, reject a fee larger than the value, reject partial withdrawals under a prohibition, quantize capitalized interest, use the policy in force over the accrued segment, reject sub-monthly 30U/360 capitalization, validate received-interest links, document the capitalization anchor.
- Installments: separate interest and fees in the schedule, reject zero-principal lines, check charge precision, bound the annuity computation with a stated error, require obligations owned by the agreement.
- Statements: bound the minimum payment and check entry precision.
- Tests for each untested branch named by the review, with exact error assertions.
- Docs: update the debt, payoff, deposit and installment text and the resource limits.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: ADDED requirements only. No existing requirement text is wrong; the new requirements state the rules the existing text left open (fees, credit, ordering, quantization boundaries, gap versus throw).

## Impact

Core sources under `Sources/VeyrandiCore/Domain/Capital/` (Debt*, Deposit*, Installment*), their tests under `Tests/VeyrandiCoreTests/Capital/`, and `docs/remaining-financial-calculations.md`. No app source, persistence or dependency change.

Breaking contract changes, with no compatibility layer (pre-release policy): `DebtPosition.overpayment` now includes excess interest and fees; `DebtPosition.interest` and `fees` are never negative; `DebtCalculationRecords` gains dated fee charges; `InstallmentLine.charges` becomes `interest` and `fees`; `InstallmentEngine.schedule` takes separate interest and fee arrays; `DepositCalculationInput` rejects more than 4096 cash flows; `DepositPolicy` rejects 30U/360 with sub-monthly capitalization; payoff and annuity results change in the sub-minor digits where quantization now applies; the gap texts for inactive debts and deposits now include the record identity.
