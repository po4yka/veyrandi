# F-141 — Income distribution position

Status: In the app.

## Purpose

Show how a compatible income value compares with a supported country or global income distribution. Explain the estimated position and the limits of its evidence.

## Scope

- Use a reviewed comparison profile and a matching income definition, population unit, geography, period, and monetary basis.
- Locate the value using distribution thresholds or a documented cumulative distribution.
- Show a supported percentile interval and equivalent top or bottom band with clear direction and tie handling.
- Identify data year, price basis, release, coverage, and whether observations or model estimates support the result.
- Offer a global position only from a harmonized global distribution; distinguish country and global results.

## Acceptance

- A value between published thresholds receives the supported band without an invented exact percentile.
- A mean, median, share, or GDP total alone cannot produce a personal rank.
- Consumption-only, unsupported-tail, or incompatible data shows why income comparison is unavailable.

## Dependencies, defaults and gates

Use the approved source distribution and its equality/precision contract; show a band where precision does not support a point. No tail extrapolation or percentile from mean/median. Income and consumption remain separate. Currency/year/PPP transforms must be approved for the selected metric.

Use the [fact family](../../insights/README.md),
[product baseline](../../product-decisions.md), and
[domain calculation rules](../../domain-model.md).
