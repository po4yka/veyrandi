# Proposal

## Why

A code review of the analytics area (root solver, capital growth, cash retention, distribution, equivalents, population reach, portfolio returns, price alignment and statistical comparison in VeyrandiCore) produced 33 verified findings. Ten of them change a stated money or return result or make a documented limit unreachable: the 4096-period limits of capital growth and time-weighted return fail after a few hundred periods, same-day cash receipts and spends depend on data-entry order, future-dated same-currency flows pass the as-of cutoff, and an approved statistical transform can cross metrics. The rest are misleading errors and gaps, validation holes and missing tests. No caller outside the tests uses these engines yet, so the contracts can change directly.

## What Changes

- Bound chained exact arithmetic with an explicit, recorded quantization boundary so the documented 4096-period limits are reachable: capital growth state and time-weighted return products are quantized half-even to 20 decimal places after every period, and the result says when a nonzero remainder was discarded. (F512, F511)
- Report capital depletion as a result: growth stops at the first period that cannot be funded and returns the partial path with a typed depletion and a gap that names the cause, instead of throwing. (G-analytics-6)
- Make cash retention independent of data-entry order and of the cutoff: within one financial day receipts come before transfers and transfers before spends, the replay stops at the window end, and units of removed records or non-liquid accounts are skipped. Gaps and summaries follow the same window and purpose filter, unmatched spending is a separate origin and amount, unused reviewed transfer weights produce a gap, transfers with more than one leg on either side need reviewed weights, and empty purpose sets are rejected. **BREAKING**: `CashReceiptOrigin` gains `unmatchedSpending`, `CashRetentionCurrencySummary` gains `unmatchedConsumed`, and some gap texts change. (F496, F497, F501, F498, G-analytics-9, G-analytics-8, F500, F499, F520)
- Make financial equivalents fail closed with typed gaps: differing earning periods and nonpositive job earnings return an unavailable result instead of throwing or summing, and a negative saving need is a credit. **BREAKING**: `SavingEquivalent` gains an optional `credit`. (G-analytics-1, G-analytics-2, F507)
- Apply the as-of cutoff to every dated analytics input: portfolio valuations and flows, CPI observations and PPP benchmark years after the cutoff make the result unavailable with a cutoff gap, in the reporting currency as well as in foreign currencies. CPI observations declare a frequency and only equal frequencies compare. **BREAKING**: `ConsumerPriceIndex.init` takes a `frequency`. (F495, F837, F509)
- Widen money-weighted return to one sign change in the date-ordered flows, which keeps a unique root for `r > -1`, and make its policy and failures precise: split the policy guard into accurate errors, require an absolute tolerance budget, rename the derivative bound to a magnitude bound, fall back to the numerical failure when the residual helper throws, and reject coefficients that quantize to zero. The solver keeps the cause of an evaluator failure. **BREAKING**: `monotonicDerivativeLowerBound` becomes `derivativeMagnitudeLowerBound`, and `AnalyticError` gains `invalidDerivativeBound` and `coefficientUnderflow`. (F502, F504, F503, F516, F518, F505, F515)
- Make statistical comparison explicit: the mismatch gap names the first differing contract field, identity strings are trimmed and validated, an income contract needs a gross or net basis, and an approved transform cannot change the metric or the unit kind. Population reach keeps the upstream reason. (F508, G-analytics-10, F494, G-analytics-4)
- Remove an O(units x openings) lookup and per-comparison string allocation in cash retention. (F520)
- Add the missing public-boundary tests for capital growth, cash retention lifecycle and window cases, distribution tails, population reach, equivalents and price alignment. (F812, F815, F510, G-analytics-11)
- Update `docs/numerical-analytics.md`, `docs/remaining-financial-calculations.md` and `docs/insights/calculation-rules.md` for each changed rule.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `financial-values`: ADDED requirements for bounded chained growth, capital depletion, as-of cutoff for analytics inputs, single-sign-change money-weighted return, money-weighted policy validation, root failure cause, equivalent unavailability, and CPI frequency.
- `capital-life-models`: ADDED requirements for same-day cash retention order, window-bound replay, participating units, window-scoped gaps, unmatched spending, reviewed transfer weights and multi-leg transfers, and purpose sets.
- `service-models`: ADDED requirements for specific statistical incompatibility reasons, income basis, transform scope, and population reach unavailability reasons.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Analytics/` and tests in `Tests/VeyrandiCoreTests/Analytics/`. Docs: `docs/numerical-analytics.md`, `docs/remaining-financial-calculations.md`, `docs/insights/calculation-rules.md`. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site, all of which are tests, in the same commit. Existing `CashReceiptOrigin` switches and gap-text assertions in tests change with the fixes.

Not changed here: `ComparisonDefinition` (Integration area) and its geography text validation, the binding of a distribution to its contract (the caller already pairs them in the `reference` tuple), and any ledger or planning contract. The design records each.
