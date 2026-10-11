# F-163 — Cross-domain insights and reviewed suggestions

Status: Planned.

## Purpose

Find useful patterns across financial domains and offer inspectable suggestions with clear limits.

## Scope

- Explain spending changes, recurring-cost burden, budget pressure, saving progress, debt costs, portfolio composition, and purchase/work equivalents.
- Flag possible duplicate, unusual, or changed charges as candidates with evidence and a dismiss or correction route.
- Build reviewed budget, goal, or repayment proposals through existing feature owners; keep observed values and hypothetical outcomes separate.
- Label uncertain, stale, incomplete, and noncausal findings. Present financial education and user review within the selected provider policy.

## Acceptance

- A suspected duplicate remains a review candidate and creates no deletion or fraud verdict.
- A proposed allocation or repayment changes nothing until its existing explicit acceptance flow is completed; statistical ranks come from validated calculations.

## Dependencies and decisions

Uses F-022, F-050–F-051, F-104–F-106, F-110–F-111, F-140–F-148, F-161, and F-165. Purchase pattern candidates belong to [F-264](../purchase-decisions/f-264-purchase-patterns.md); this feature may explain them as reviewed candidates, and the local calculation needs no AI. Keep suggestions as versioned drafts under [domain rules](../../domain-model.md); retain dismissal for that proposal/source revision until changed evidence merits review. Show missing evidence and uncertainty rather than invented confidence. Eligibility and permitted task boundaries need provider evidence. Human review does not waive provider restrictions or applicable financial requirements.
