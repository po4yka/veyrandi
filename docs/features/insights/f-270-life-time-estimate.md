# F-270 — Life-time estimate

Status: In the app.

## Purpose

Give a person who opts in a group estimate of remaining life time, and show the work time of a cost as a share of that estimate. The estimate is the average of a population with a wide range. It is not a forecast for one person and not medical advice. No text says that a purchase shortens life.

## Scope

- An optional life-time profile: country of residence, birth year, and life-table choice (female, male, or combined). The first launch offers it once with a skip action; the full profile is in Settings › Privacy › Personal facts.
- A baseline from a bundled single-age life table: United Nations World Population Prospects 2024, estimate year 2023, CC BY 3.0 IGO. No network retrieval and no table of another country.
- A risk adjustment `q' = 1 - (1 - q)^m`, limited to 0.5 to 5, only with a model that is calibrated to the bundled table. With no calibrated model the profile offers no risk factor and the estimate uses the population table.
- A median with a 10th to 90th percentile range in whole years, with the sources, the method, and the statement that this is a group estimate.
- The life-time share of a cost: work hours divided by remaining years × 8,766 hours, shown as a range. A share below 0.01% shows the work time only.
- A day count from the median, with "≈", that decreases by one each calendar day to zero. No date of death and no timer to the second.
- A day-count block on the Overview dashboard and a period chip in the Overview lead.
- The average pay of the country that the form has selected, from a [bundled table](../../insights/data-sources.md#average-earnings-by-country) of 42 countries. Each other country has no value.
- The profile stays on the device of entry. It is absent from book sync, shared books, exports, AI requests, logs, and diagnostics.

## Acceptance

- Survival of 0.9 after 30 years, 0.5 after 40 years, and 0.1 after 50 years gives a median of 40 years and a range of 30 to 50 years.
- A cost of 87,660 at 20 per eligible hour is 4,383 work hours; with a range of 30 to 50 years the share is 1.0% to 1.7%.
- A cost of 120 at 20 per eligible hour shows 6 hours of life and no percent.
- A profile first saved on 1 July 2026 with a median of 40 years shows ≈ 14,610 days, and ≈ 14,609 days on 2 July 2026.
- With no profile, no screen shows an estimate, a counter, or a share, and the earning-time results of F-144 do not change.

## Dependencies, defaults and gates

The share uses the default earning basis of F-144. Smoking, alcohol, body-mass, and physical activity inputs stay off until a model meets the calibration gate of the [calculation rules](../../insights/calculation-rules.md#life-time-estimate). A country without an approved table gives an unavailable estimate. Local calculation needs no network and no AI.

Use the [fact family](../../insights/README.md), the [product baseline](../../product-decisions.md), and the [brand boundary](../../brand-origin.md#what-hours-of-life-means).
