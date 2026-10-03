# J-070 — Prepare a comparison profile

Status: Planned.

## Goal and linked features

Prepare a personal value with a clear statistical basis before requesting a rank. Uses F-140, F-043, F-047, F-150, and F-152.

## Preconditions

The user can open a private comparison without location permission. A synthetic distribution requires annual household income split equally between eligible adults. The example household has two eligible adults and two children. Its reviewed compatible income is 96,000.

## Main path

1. Open comparison setup and select the country manually. Choose income and inspect its required definition and population unit.
2. Select the reference period and currency. Inspect which tax, benefit, capital, or imputed components the chosen contract requires.
3. Review available ledger proposals. Supply missing required components and distinguish unknown fields from explicit zero values.
4. Confirm the complete 96,000 household value and two-adult allocation. Inspect the 48,000 comparison value per adult.
5. Save the comparison profile and open the matching distribution selection. Keep the source ledger unchanged.

## Result

The profile retains its original value, accepted allocation, period, and completeness state. Children were not included in the adult denominator. No rank is shown before a compatible distribution is available.

## Recovery and alternatives

An unknown required component blocks comparison and offers profile correction. An incompatible unit requires a new reviewed basis. Cancellation discards unaccepted comparison inputs without changing records.

## Selected defaults and activation gates

Collect only components needed by the selected income/consumption/net-wealth metric. Support explicit person/household allocation and ownership shares; retain the profile locally until changed/deleted. Incomplete components produce a warning or unavailable rank, never salary-as-total-income substitution.

Follow [F-140](../../features/insights/f-140-comparison-profile-and-basis.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
