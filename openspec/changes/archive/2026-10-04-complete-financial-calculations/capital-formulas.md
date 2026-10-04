# Capital calculation contracts

These Core calculations use exact rational amounts. They retain the common read,
record revisions, formula name, full typed inputs and explicit gaps. A pure result
does not post a movement or perform a payment. Native amounts remain in their
original currency. FX uses the captured common-read observations.

## Debt

`DebtEngine.evaluate` reduces one `DebtCalculationInput`.
`evaluatePortfolio` also validates actual caps across distinct debts.
`DebtCalculationRecords` has terms, dated settlements and actual events.
`DebtCalculationPolicy` selects dated terms or an explicit interest-free contract,
a named day count and opening fees. No absent rate is assumed to be zero.

For each economic segment, `interest = principal * annualRate * yearFraction`.
Boundaries are opening, cutoff, effective-rate changes and effective settlement
dates. The interval includes start and excludes end. Settlements apply before
accrual on that financial day. At equal dates, noncash reductions precede cash
payments; stable record IDs resolve ties. Missing intervals and overlapping
terms fail. Trashed records have no effect; archive preserves effects.

Principal, interest and fees remain separate. Principal paid above the debt is
an explicit credit. Interest and fee balances can also show paid credits.
Waiver/write-off amounts cannot exceed the amounts owed. A payment requires a
live actual in the correct direction and on the resolved financial date.
`DatedDebtSettlement.actualParts` supports separate principal, interest and fee
components without hiding interest in ledger principal. Parts conserve actual
money and each actual component has a global cap. Collected receivable fees can
use an income component with an explicit fee portion. Noncash settlement cannot
carry actual parts. Foreign actuals retain their accepted conversion basis.

## Payoff scenarios and installments

`DebtPayoffEngine` simulates explicit dated budgets and minimums. Minimums are
paid first; surplus follows avalanche (highest current annual rate), snowball
(smallest reporting-currency amount owed), or a complete explicit priority.
Stable debt IDs resolve ties. Fees and payment pauses are explicit. A pause
stops proposed payment, not interest. Explicit future fees are processed even
when opening principal is zero. Accepted future payments, waivers and
write-offs are applied before proposed payments and do not produce another
planned expense. Credits remain separate.

Mixed-currency loans use exact captured FX multipliers for the common budget.
The scenario holds those multipliers constant; it predicts no future FX rate.
Missing FX makes the run unavailable. Native principal, interest, fees and
credits retain their currencies. Accrued interest is quantized half-even at a
scenario event boundary. Allocation and completion use exact values, including
sub-minor amounts. Money fields are displays; `exactPrincipal`, `exactInterest`,
`exactFees` and `remainingExact` preserve allocation and completion evidence.
Infeasible minimums, negative amortization and horizon exhaustion are explicit.
Avalanche is an ordering rule; it is not a proof of optimality under fees.
The run allows at most 128 loans, 4096 payment dates and 36600 elapsed days.

`InstallmentEngine.schedule` floors equal principal portions to minor units and
places the complete residual in the last installment. Principal 100 across three
dates is 33.33, 33.33, 33.34. Charges remain separate. Dates must be unique and
ordered, and there are at most 4096 dates. Cancelling a schedule does not waive
principal. Principal obligations must be effective payable records.

`InstallmentEngine.amortization` accepts an explicit effective period rate `i`.
The annuity payment is `P * i * (1 + i)^N / ((1 + i)^N - 1)`; at zero rate it
is `P / N`. Checked integer exponentiation and exact rational arithmetic compute
the payment. Each period rounds payment and interest half-even to native minor
units, caps repayment at the amount owed and clears the complete residual in
the last installment. Period rate is not inferred from annual APR. Fees remain
separate. Negative amortization fails. Principal 1000, period rate 0.01 and
three periods produce payments 340.02, 340.02 and 340.03.

## Deposits and day counts

`DepositEngine` splits at effective terms, cash flows and capitalization dates.
For simple interest, `gross = sum(balance * rate * yearFraction)`.
At each capitalization, net accrued interest joins the balance.
`userTax = grossSegment * selectedUserRate`; it is a scenario assumption.
The engine never creates a received-interest component.

ACT/365 Fixed uses actual days / 365, including leap days. ACT/360 uses actual
days / 360. The named 30/360 numerator is `360 * yearDifference +
30 * monthDifference + adjustedEndDay - adjustedStartDay`:

- `thirty360ISDA`: start 31 becomes 30; end 31 becomes 30 when original start
  is 30 or 31. This is the 30/360 ISDA bond-basis convention.
- `thirtyE360`: both 31 endpoints become 30.
- `thirtyU360`: US/SIA with end-of-February handling; a last-February start
  becomes 30, and a last-February end also becomes 30 when both endpoints are
  last-February dates. End 31 becomes 30 when adjusted start is 30.

The ambiguous `thirty360` case was removed directly under the pre-release rule.
Rate/cash boundaries use each whole economic segment; daily partitioning is not
used for non-additive 30/360 conventions. Capitalization retains the opening
phase and clamps missing month days. Weekly weekdays are ISO Monday 1 to Sunday 7.
Terms cannot overlap. Missing rate intervals, an excessive withdrawal and a
prohibited early close fail. Early close can impose a stated fee or replace the
rate for the whole retained scenario. Flows must be inside the agreement.
The accrual horizon is at most 36600 elapsed days.

## Holdings and cost basis

`AssetPositionRun` folds dated movements and corporate actions after the position
anchor. A split multiplies quantity and preserves total basis. A conversion uses
an explicit preserve, fraction, replacement or unknown basis treatment.
Quantity reductions cannot oversell. Movement cost must be supplied to keep a
known basis. A known acquisition into an empty position initializes its cost;
it does not invent an unknown opening cost. Ownership remains separate from
nominal quantity. Distributions
are separate money values; they change neither quantity nor lot basis.

`CostBasisEngine` has pure inventory/disposal/split/transfer transformations and
a record-backed history evaluator. History resolves trade/event/disposal links,
checks actual gross, fee and direction, and processes dated trades once. Actual
cash component selections cannot be reused by another trade. Acquisition lots
conserve purchased quantity and known gross plus acquisition fees. Historical
trades are included before the position anchor; anchor quantity must reconcile.
Future disposals do not reduce current inventory. Corporate conversion and
quantity adjustment use a reviewed replacement lot inventory with explicit basis
and quantity conservation.

FIFO consumes oldest lots, then stable lot ID. Selected-lot quantities must equal
the sale and cannot exceed any lot. Average cost is total known cost / total
quantity; physical quantities are consumed by FIFO. Partial basis is exact:
quantity 1 from quantity 3 costing 100 consumes 100/3 and leaves 200/3.
Unknown cost yields unknown gain. `netProceeds = gross - disposalFees` and
`gain = netProceeds - disposedBasis`. Splits and transfers preserve exact costs.
Pure transforms do not establish an accepted cash link; the history seam does.

## Valuation, allocation and economic worth

`ValuationEngine` selects an explicit quote or the newest eligible observation,
with optional manual precedence. Quotes must be effective, dated no later than
cutoff, observed by the selected instant, and unexpired. A provider needs an
explicit maximum age. Conflicting equal-date/equal-instant prices fail.
`ownedValue = nominalQuantity * ownership * selectedUnitPrice`.
Missing/stale price makes value unavailable; missing FX is a coverage gap.
The selected quote and full holding remain in the result. Holding and valuation
reads must share the current basis.

`PortfolioAllocationEngine` requires complete positive total value and targets
summing to one. `currentWeight = value / total`, `difference = currentWeight -
targetWeight`, and `rebalanceValue = total * targetWeight - value`.
Multiple positions in one asset are grouped; the same position cannot enter
again. Valuations must use the same basis, cutoff, currency and captured FX.
Zero total and incomplete valuation are unavailable rather than divided by zero.

`NetWorthEngine` reduces explicitly resolved economic identities:
`signedCash + ownedAssets + receivables - distinctLiabilities`.
Linked signed account and debt representations share one identity. Equal signed
values enter once; conflicting values fail. Funding assignments and goals add
no wealth. Unknown values and missing FX remain gaps, while `knownTotal` retains
the known subtotal. Negative wealth is valid. There are at most 4096 positions.
A trusted adapter must supply the economic links; a string identity is not access
authorization or proof of a storage relationship.
