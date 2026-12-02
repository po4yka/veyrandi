## Context

This is stage 5 of the life-time work. It adds the delay of financial independence for a cost and the remaining healthy years. It depends on `add-life-time-display` (the earning basis and the purchase check line) and on `add-life-time-estimate` (healthy years use the estimate). The earlier single change was split by stage, as the owner decided on 2026-11-27.

The delay reuses the saving inputs of F-145 where they exist. The inputs and results are in Settings › Privacy › Personal facts, and the delay is one more line of "Before you buy" in the purchase check.

## Goals / Non-Goals

**Goals:**

- Show the delay of financial independence for a cost, with each assumption visible and labelled as a scenario.
- Show healthy years only where an approved source and method exist.

**Non-Goals:**

- A hidden default for the withdrawal rate or the real return.
- A claim that a purchase changes the length of life or health.
- Healthy life expectancy from a source with conflicting terms (WHO).

## Decisions

### 1. Financial independence delay

Use the person's yearly spending `E`, yearly saving `S`, current savings `P`, withdrawal rate `w` and real yearly return `r`. Require finite inputs, nonnegative spending and cost, positive saving and withdrawal rate, and a return above −100%. A one-time cost reduces `P` by its amount. A recurring yearly cost increases `E` and reduces `S` by its amount. Check the inputs again after the cost.

For each scenario set the target to `T = E / w`. If `P ≥ T`, the time to target is zero. Otherwise use end-of-year saving and report fractional years. At zero return use `N = (T - P) / S`. At nonzero return, the target is unreachable if `S + rP ≤ 0`, or if `r < 0` and `T ≥ S / (−r)`. For a reachable target use `N = log1p(r × (T − P) / (S + rP)) / log1p(r)`. Report the difference between the two times (with cost minus without cost). Report an unavailable reason if either scenario is invalid or has no finite time to target.

The app has no hidden default for `w` and `r`. The input screen shows two published reference values for `w`: 4% (Bengen 1994, United States data) and 2.31% (Anarkulova et al. 2025, 38 developed countries, 5% chance of ruin). The result is a scenario and is labelled as one; it reuses the saving inputs of F-145 where they exist.

### 2. Healthy years

Task 1.1 read the sources on 2026-12-02.

**Ages in `hlth_hlye`.** The Eurostat API (`https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/hlth_hlye`, updated 2026-07-17) gives healthy life years and life expectancy only at three ages: at birth (`HLY_Y0`), at 50 (`HLY_Y50`), and at 65 (`HLY_Y65`). It has the sexes total, female and male, the years 2004 to 2024, and 33 areas (EU-27, Iceland, Norway, Switzerland, the United Kingdom, and two EU totals). A profile age is rarely 0, 50 or 65, so `hlth_hlye` alone cannot give the healthy years of a profile.

**Method: Sullivan.** Eurostat calculates `hlth_hlye` with the Sullivan method from the EU-SILC prevalence of a long-standing limitation in usual activities (GALI). The app uses the same method with the same prevalence and the bundled WPP 2024 life table of the profile:

- Prevalence: Eurostat `hlth_silc_12` ("Level of disability (activity limitation) by sex, age and income quintile"), unit `PC`, `lev_limit=SM_SEV` (some or severe), `quant_inc=TOTAL`, year 2024, sexes `T`, `F`, `M` for the life-table choices combined, female, male. Age bands: 16–24, 25–34, 35–44, 45–54, 55–64, 65–74, 75–84, 85 and over.
- Calculation for age `x`: healthy years = Σ over ages `a ≥ x` of `L(a) × (1 − π(a)) / l(x)`, where `l` is the survivors of the life table, `L(a) = (l(a) + l(a+1)) / 2`, the open age class has `L = l(open) / m(open)`, and `π(a)` is the prevalence of the band that holds `a`. The result is an average (an expectation), not a median, and the screen says so.
- Ages below 16 have no prevalence; for them the healthy years are unavailable with a reason.

**Calibration gate.** For each country and life-table choice, the method must give the published `HLY_Y50` and `HLY_Y65` of 2024 within 1 year; a pair that fails is not bundled. A Swift test repeats this check on the bundled data. Result on 2026-12-02: 28 countries (EU-27 except Luxembourg, which has no 2024 value, plus Norway and Switzerland) × 3 choices pass; the largest difference is 0.66 years (Cyprus, total, at 50). Iceland and the United Kingdom have no 2024 data. Every other country has no approved source, and its healthy years are unavailable with a stated reason.

**Reuse terms.** Read on 2026-12-02 at `https://ec.europa.eu/eurostat/web/main/help/copyright-notice`: reuse of Eurostat statistical data for commercial or non-commercial purposes is authorised provided the source is acknowledged; a modification of the data must be stated clearly, with a disclaimer that Eurostat is not responsible. The app names Eurostat and the two datasets, says that Veyrandi computed the value with WPP 2024 life tables, and shows the disclaimer (the same rule as the income comparison, ADR 0039). WHO healthy life expectancy has conflicting terms and is not used.

The remaining life time does not depend on the healthy years. The life-time share against healthy years uses the same hours as the life-time share and the average healthy years.

### 3. Interface placement

Add the delay as a line in the purchase check. Personal facts holds the scenario inputs and results. Apply the wording and Hide amounts rules of the `life-time-display` capability to each financial result.

## Risks / Trade-offs

Show the assumptions with the result so that a person can identify the inputs used for the scenario.

## Open Questions

Resolved by the owner on 2026-11-27:

- Extra methods: the financial independence delay and healthy years.

Resolved by task 1.1 on 2026-12-02: `hlth_hlye` gives the ages 0, 50 and 65 only; other ages use the Sullivan method of decision 2.
