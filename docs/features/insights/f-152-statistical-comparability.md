# F-152 — Statistical normalization and comparability

Status: In the app.

## Purpose

Align a user's selected financial basis with public statistics before calculating a comparison or time equivalent.

## Scope

- Match income or wealth definition, tax basis, person or household unit, equivalization, age cohort, geography, and reference period.
- Keep wage averages, medians, percentile thresholds, group means, and shares distinct.
- Record currency conversion direction, factor purpose, benchmark year, price basis, and every transformation.
- Separate purchasing power parity from market exchange rates and CPI adjustments from item-price changes.
- Preserve negative net wealth and missing values; prohibit fabricated cohorts, percentile detail, or population denominators.

## Acceptance

- A synthetic compatible comparison shows its original values and reproducible transformations without changing ledger records.
- Consumption data presented as income, a household mean used as an adult threshold, or a mismatched conversion basis suppresses the result with a specific reason.

## Dependencies, defaults and gates

Allow only explicit metric-contract transformations and supported interpolation inside the source range. Match population, gross/net, period, ownership and year; incompatible inputs produce unavailable. Default rounding follows the exact domain calculation policy; do not invent missing work schedules or household sizes.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
