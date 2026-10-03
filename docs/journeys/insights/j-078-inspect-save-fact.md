# J-078 — Inspect, save, and revisit a financial fact

Status: Planned.

## Goal and linked features

Understand a fact before keeping or sharing it. Features: F-140–F-148, F-150–F-153, F-082.

## Preconditions

The user has selected a supported metric and profile. A compatible statistical snapshot is available; an unsupported ranking is not replaced by another metric.

## Main path

1. Open an eligible fact. Read whether it describes income, net wealth, working time, savings time, or a hypothetical scenario.
2. Open details. Review personal inputs, formula, reference year, population, source, uncertainty, and rounding.
3. Correct an input or change a comparison country. Recalculate from a compatible snapshot and review any newly unavailable result.
4. Save a labeled snapshot. When revisiting after an update, compare the retained basis with the current result before replacing or sharing it.

## Result

A fact can be traced to its input and dataset versions. A change in measured finances remains separate from a change in comparison data.

## Recovery and alternatives

If the source is missing, incompatible, withdrawn, or too old for the approved policy, show why the result is unavailable. Offer another supported metric only as an explicit choice. Hide or unfavorite a card without changing the ledger. A saved snapshot retains its original label and date.

## Selected defaults and activation gates

Select only eligible deterministic facts; default feed is local and refreshes after relevant input/source changes. Saved facts retain immutable input/source snapshots with stale notices until deletion. Notifications are topic opt-in. AI may explain evidence under separate consent but cannot invent figures.

Follow [F-148](../../features/insights/f-148-personal-fact-feed.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
