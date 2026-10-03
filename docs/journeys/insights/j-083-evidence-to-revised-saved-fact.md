# J-083 — Fact evidence through a revised saved result

Status: Planned.

## Goal and linked features

Keep a saved statistical fact explainable when its source becomes stale or is revised. Linked features: [F-148](../../features/insights/f-148-personal-fact-feed.md), [F-151](../../features/insights/f-151-statistical-data-retrieval.md), [F-153](../../features/insights/f-153-statistical-provenance-and-availability.md).

## Preconditions

A synthetic fact uses an observed distribution from an earlier year and a permitted snapshot. Its publication and retrieval dates differ. A later revision changes an underlying estimate.

## Main path

1. Open the fact's evidence. Inspect the source, metric, observation period, release, retrieval time, coverage, attribution, and calculation basis.
2. Save the fact under its defined retention policy. Display survey or estimated status and the actual percentile resolution.
3. Validate the revised source and identify affected results. Present the new estimate with a revision explanation rather than treating it as a change in the user's finances.
4. Reopen the saved result and compare its original basis with the current revision. Disconnect and inspect any allowed snapshot with its age label.

## Result

The user can distinguish a statistical revision from a personal financial event. Recent retrieval does not make an old observation real-time. Both the original saved basis and current availability follow declared retention rules.

## Recovery and alternatives

Missing release dates stay unknown. New incompatible data cannot silently replace an older compatible basis; its continued use needs a visible policy and age label. Source uncertainty cannot invent a confidence interval.

## Selected defaults and activation gates

Determine stale/review thresholds from each approved publication schedule. Show reference year, vintage, source links, coverage and uncertainty; source revisions mark retained facts historical/stale and create a new current result. Latest available does not imply recent measurement or universal coverage.

Follow [F-153](../../features/insights/f-153-statistical-provenance-and-availability.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
