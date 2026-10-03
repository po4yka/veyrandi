# F-153 — Statistical provenance, freshness, and uncertainty

Status: Planned.

## Purpose

Make every statistical fact understandable through its evidence, age, uncertainty, and limits of availability.

## Scope

- Show institution, dataset, metric, official source link, attribution, release or revision, and reference period.
- Distinguish observation year, publication date, dataset update, retrieval time, and last successful validation.
- Identify survey observations, estimates, interpolation, extrapolation, imputation, and relevant coverage gaps.
- Explain percentile resolution, uncertainty, stale snapshots, and incompatible inputs; label any older compatible basis selected under an explicit policy.
- Suppress unsupported conclusions while keeping the explanation and manual financial tracking available.

## Acceptance

- A synthetic saved fact can reopen the evidence and calculation basis that produced it, even when a later release changes the displayed estimate.
- A recent retrieval of an older observation cannot be labeled current-year or real-time; missing uncertainty metadata cannot become an invented confidence interval.

## Dependencies and decisions

Depends on F-148, F-150 through F-152, and accessible presentation. Age thresholds, revision notices, saved-fact treatment, uncertainty display, and source-link retention remain open. Latest available data is not a guarantee of recent measurement or universal coverage.
