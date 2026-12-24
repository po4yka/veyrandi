# F-143 — Population reach and cohorts

Status: Rules only.

## Purpose

Translate a supported distribution position into an estimated population range. Explain whose values are below or above the reviewed value.

## Scope

- Use population totals that match the rank's unit, geography, age coverage, reference year, and source method.
- Carry percentile resolution, ties, source uncertainty, and rounding into any count or top/bottom statement.
- Name adults, persons, households, or supported cohorts in the result; distinguish a count from a survey sample size.
- Offer age or other cohort comparisons only when the corresponding distribution and denominator are available.
- Show why a count, cohort, or global comparison cannot be produced while keeping supported results usable.

## Acceptance

- A synthetic 60–70% lower-value interval among 10,000 matching adults produces approximately 6,000–7,000 adults, with its basis visible.
- An adult rank is never multiplied by an all-age world population or an unrelated current population total.
- Missing cohort distributions, tied values, or incomplete geographic coverage prevents an unsupported exact count.

## Dependencies, defaults and gates

Use the same geography/year/population unit as the distribution. Report approximate rounded counts or ranges consistent with source precision and ties. An adult denominator cannot be replaced by all ages, or a cohort distribution by a median.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
