# F-152 — Statistical normalization and comparability

Status: Planned.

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

## Dependencies and decisions

Depends on F-140 through F-147 and F-150. Matching tolerances, annualization, interpolation, rounding, and acceptable year alignment remain open. No constant household size, work schedule, conversion rate, or distribution tail is invented.
