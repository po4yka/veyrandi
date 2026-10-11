# F-264 — Personal purchase patterns

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Show when and where purchases happen and which ones the user marked not worth it.

## Scope

- Group answered reviews by category, payee, weekday, time band (06–12, 12–18, 18–22, 22–06), and days after an income actual (0–2, 3–7, 8 or more).
- Show the not-worth-it rate, Not worth it divided by answered, only with 5 or more answers. Else show "{n} of 5 answers".
- Show small purchases below a user threshold as a count and total for a period, not as a savings projection.
- Recompute after an edit, deletion, or new answer. Link each figure to its records.
- Offer optional AI explanation only as a reviewed candidate. The calculation needs no AI.

## Acceptance

- 4 of 6 answered purchases after 22:00 are Not worth it. The insight shows "4 of 6 purchases after 22:00 marked not worth it".
- A group with 4 answers shows "4 of 5 answers" and no rate. Deleting one actual from a group of 5 answers gives this state.
- 14 purchases below 10.00 in October total 86.40; the line shows only the count and total.

## Dependencies, defaults and gates

Answers come from [F-263](f-263-purchase-review-return-windows.md). Patterns are facts about answers, not causes, scores, or advice. A time band uses the local time of the record; a date-only record goes to "No time". Explanations follow [F-163](../ai/f-163-analysis-insights-suggestions.md) and the [fact family](../../insights/README.md). AI candidates stay unavailable until F-163 ships in delivery slice 6. A pattern leads to a [F-265](f-265-spending-commitments.md) commitment only by user action. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
