# J-028 — Explain and correct a reported amount

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Follow a report total to its source records, optionally explain it, and correct a mistaken record.

[F-003](../../features/records/f-003-transaction-changes.md), [F-013](../../features/records/f-013-ledger-search-and-navigation.md), [F-047](../../features/planning/f-047-reports-filters-drilldown.md), [F-048](../../features/planning/f-048-charts-heatmaps-money-flow.md), [F-049](../../features/planning/f-049-period-comparison-year-review.md), [F-051](../../features/planning/f-051-ai-financial-analysis.md), [F-076](../../features/experience/f-076-ai-consent-usage.md), [F-082](../../features/experience/f-082-accessible-adaptive-ui.md).

## Preconditions

A selected period contains included expenses of 30 and 20 in one category. The report shows 50, with readable text values beside its chart.

## Main path

1. Open the category chart and drill into the two included records.
2. Compare the period with another period using visible date and inclusion rules.
3. If AI is enabled, approve the stated data scope and inspect an explanation linked to its input period.
4. Correct the 20 expense to 15. Return to the report and inspect the new total of 45.

## Result

The saved correction replaces the old effect. Can the user explain 45 from records without a chart or AI response? Yes. Any retained explanation identifies stale inputs after correction.

## Recovery and alternatives

Empty or incomplete data shows its state. Denied AI consent leaves manual drill-down available. A failed correction retains 50 and explains the failure.

## Decisions

Current reports recompute by input revision; retained explanations/snapshots remain historical and show stale or incomplete basis. The UI specification must define accessible chart selection. AI route availability requires separate evidence. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
