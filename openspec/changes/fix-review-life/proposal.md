# Proposal

## Why

A code review of the life calculations (shared bills, business and manual tax, habits, shopping, warranties, work pay, contexts and calculation snapshots in VeyrandiCore) produced 38 findings: 31 confirmed and 7 uncertain after verification. They show that bill and business engines reject valid linked repayments and valid rounded foreign claims, that one stale record makes a whole habit, shopping or business calculation throw, that habit streaks reset on slots that have not happened, that shift durations pass through `String(Double)`, and that several guards have no test.

## What Changes

- Bills: report a future bill actual as a gap and not as a throw. Run the bill-membership check on removed shares. Accept a balanced linked principal receipt as a repayment actual in the bill and business engines. Throw a distinct missing-reference error when no accepted conversion basis exists. Quantize the aggregate native claim to the component's minor units before the cap check. Order participant rows canonically. Add received and forgiven totals so the summary reconciles. Bound a dispute by the share, and report it as the smaller of the dispute and the remainder. (F490, F470, G-life-1, G-life-4, F482, F477, F468, F481)
- **BREAKING**: add `LifeCalculationEngine.validateBillPortfolio` for receivable Debt coverage and actual claims across bills. `BillSummary` gains `receivedTotal` and `forgivenTotal`. (G-life-2, F469, F468)
- Business and manual tax: require a live client with the client role, validate the tax rate as a fraction, keep the summary when one tax rule does not cover the period end, and flag negative net expenses without raising the tax base. (F471, F480, F484, F487)
- Snapshots and contexts: include the space in the selection order, validate and sort source vintages, check the coverage reason, require an active initial snapshot record, reject duplicate context links, and name the two apportionment rules. **BREAKING**: `ContextLink.validateApportionedTotal` is renamed `validateFullyApportioned`. (F492, F479, F491, F841)
- Habits: ignore trashed occurrences and occurrences outside the history period in slot validation, require an expense or fee component on a consumed link, keep future slots out of the streak and unknown counts, split the missing-estimate and missing-rate gaps, and index lookups. **BREAKING**: `HabitSummary` gains `upcoming`. (F463, F723, G-life-9, F461, F462, F485, F464)
- Shopping and warranty: ignore unlinked removed items, report the item limit as out of range, and return no `daysRemaining` for an expired warranty. (F475, F493)
- Work pay: use exact whole milliseconds for paid duration, validate quantities per pay basis, and reject overlapping shifts of one job. **BREAKING**: `ShiftTiming` gains `paidMilliseconds`. (F483, F488, G-life-7)
- Document that Job, OwnedItem, ShoppingList and WorkEstimate links are scope-checked only. Add BillSettlement to the model inventory. (G-life-6, G-life-11)
- Add the missing boundary tests for bills, split bills, business, habits, warranties, shopping and work pay. (F818, F845, F807, F810, F809, F808)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `capital-life-models`: ADDED requirements for future bill actuals, bill portfolio caps, removed bill shares, linked principal repayment actuals, accepted conversion basis, native claim quantization, bill summary order and totals, bill dispute bounds, bill settlement records, business client eligibility, business refunds and tax rule coverage, life rate bounds, snapshot and context invariants, habit occurrence validation, habit future slots and estimate gaps, shopping list items, warranty days remaining, work pay duration, quantities and overlap, and unconsumed life links.

## Impact

- Code: `Sources/VeyrandiCore/Domain/Life/`. Two mechanical edits outside the area: `DebtCalculationValidation.actualLimit` (new parameters, same rule) with its two callers in `Domain/Capital/`, and `CalculationEvaluation.makeSnapshot` (metadata check) in `Domain/Calculation/`.
- Tests: `Tests/VeyrandiCoreTests/Life/` and `Tests/VeyrandiCoreTests/FinancialCalculations/`.
- Docs: `docs/remaining-financial-calculations.md`, `docs/domain-model.md`, `docs/data-model.md`, `docs/business-models.md`.
- Pre-release policy: no migration or compatibility shim. Every call site changes with its contract.

## Follow-up

- Capital area, command path: no production caller invokes `LifeCalculationEngine.validateBillPortfolio` yet, and `DebtSettlement` claims are not checked against bill settlements (F469). Add one debt portfolio claim check that includes bill settlements when the command path for bills and debts exists. This change closes the bill side only.
