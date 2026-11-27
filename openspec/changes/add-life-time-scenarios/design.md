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

Healthy years need a source that gives healthy life years by age, or ill-health prevalence by age for the Sullivan method. Eurostat `hlth_hlye` (2024, EU-27 except Luxembourg) has confirmed reuse terms; the research did not read which ages it gives. WHO healthy life expectancy has conflicting terms and is not used. The first slice therefore shows healthy years only where task 1.1 confirms an approved source and a method, and shows "unavailable" elsewhere. The remaining life time does not depend on it.

### 3. Shared decisions from the display change

This change takes from `openspec/changes/add-life-time-display/design.md`, decision 3 (interface placement), the purchase check row (the delay is one more line) and the Personal facts row. It follows decision 2 of that file: the text names work time and never states that a purchase changes the length of life.

Hide amounts covers each financial independence figure, as decision 2 of that file states.

## Risks / Trade-offs

The earlier change recorded no risk that is specific to this stage. The risks of `openspec/changes/add-life-time-display/design.md` apply to each value that follows the display unit.

## Open Questions

Resolved by the owner on 2026-11-27:

- Extra methods: the financial independence delay and healthy years.

Open:

- Which ages does Eurostat `hlth_hlye` give, and is a healthy-years value possible for other ages? Task 1.1 answers this.
