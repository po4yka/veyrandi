# J-082 — Basis alignment through a reproducible comparison

Status: Planned.

## Goal and linked features

Produce a comparison only after its user and statistical bases agree. Linked features: [F-150](../../features/insights/f-150-statistical-source-contracts.md), [F-152](../../features/insights/f-152-statistical-comparability.md), [F-153](../../features/insights/f-153-statistical-provenance-and-availability.md).

## Preconditions

A synthetic user selects annual household net income. Available candidates include an adult pre-tax threshold, a household consumption mean, and a compatible net-income distribution with documented units.

## Main path

1. Inspect the profile's period, tax basis, household definition, currency, and reference date. Request missing information without guessing household size.
2. Compare each candidate's contract. Reject the incompatible threshold and consumption mean with a concrete explanation.
3. Select the compatible distribution and inspect its price basis and conversion policy. Apply only supported period and currency transformations.
4. Open the derived result and reproduce it from original input, accepted statistical values, transformation factors, and rounding. Confirm that a negative wealth input would remain a separate wealth calculation.

## Result

The comparison carries a reproducible basis. A market exchange quote is not used as purchasing power parity, and a mean cannot substitute for a percentile threshold. Ledger values are unchanged.

## Recovery and alternatives

Missing conversion metadata, cohort mismatch, unsupported tails, or unacceptable year alignment suppresses the result. The user can revise the profile explicitly or retain an unavailable fact explanation.

## Selected defaults and activation gates

Allow only explicit metric-contract transformations and supported interpolation inside the source range. Match population, gross/net, period, ownership and year; incompatible inputs produce unavailable. Default rounding follows the exact domain calculation policy; do not invent missing work schedules or household sizes.

Follow [F-152](../../features/insights/f-152-statistical-comparability.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
