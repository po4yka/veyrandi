# J-113 — Review an AI finding and accept a separate proposal

Status: Planned.

## Goal and linked features

Review an AI finding and accept a separate proposal. Features: F-022, F-050, F-104, F-163, F-165, F-166.

## Preconditions

The selected period has records and an available approved analysis route. Suggestion acceptance uses existing domain flows.

## Main path

1. Generate a review and inspect evidence for a changed recurring charge, unusual expense, or budget pressure.
2. Dismiss a false positive or correct its source through the normal record-edit flow.
3. Open a proposed budget or repayment scenario. Review assumptions and authoritative computed amounts.
4. Explicitly accept a valid proposal in its owning feature; retain analysis and action histories separately.

## Result

Findings remain candidates. Only the separate user-confirmed flow applies a valid local plan change.

## Recovery and alternatives

An uncertain anomaly cannot label fraud or delete a payment. Insufficient evidence or a provider policy refusal leaves a manual review path. Recompute after source correction before offering the same finding again.

## Decisions

Suggestions are versioned drafts; selected items require explicit ordinary command confirmation and current version/access checks. Keep dismissal for the proposal/source revision until evidence changes. Provider task eligibility remains a gate; no autonomous financial action is added.
