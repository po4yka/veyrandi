# J-073 — Read population reach

Status: Planned.

## Goal and linked features

Read an estimated lower-value population range and inspect cohort eligibility. Uses F-141, F-142, F-143, and F-150–F-153.

## Preconditions

A synthetic validated distribution places the reviewed value above 60–70% of 10,000 adults in the same geography and reference year. The example has no tied values. No compatible age-specific distribution is available. All numbers are synthetic acceptance values.

## Main path

1. Open the supported income or wealth result and select its population explanation.
2. Inspect the named adult population, geography, year, and matching total of 10,000. Confirm that this total is not the survey sample size.
3. Read approximately 6,000–7,000 adults with lower values and 3,000–4,000 with higher values under the stated interval convention.
4. Inspect the result's precision and source limitations. Confirm that the count retains the same historical basis as the distribution.
5. Select an age cohort. Read why an age-specific percentile and count are unavailable, then return to the supported whole-population result.

## Result

The population range has a visible denominator and retains percentile uncertainty. Unsupported cohort and current-world-count claims are withheld without hiding the valid historical comparison.

## Recovery and alternatives

Missing population totals, mismatched years, tied values without an accepted rule, or partial world coverage blocks the affected count. A cohort median can be shown only as a median, not converted into a rank.

## Selected defaults and activation gates

Use the same geography/year/population unit as the distribution. Report approximate rounded counts or ranges consistent with source precision and ties. An adult denominator cannot be replaced by all ages, or a cohort distribution by a median.

Follow [F-143](../../features/insights/f-143-population-reach-and-cohorts.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
