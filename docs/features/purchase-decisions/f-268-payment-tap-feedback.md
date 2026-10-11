# F-268 — Payment tap feedback

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

After a Wallet tap, show the draft's effect on the envelope and allowance, marked "Not confirmed".

## Scope

- Use the draft from the Wallet capture route to calculate the envelope and the allowance after the payment.
- Show a notification or snippet "{amount} at {merchant} · {left} left in {envelope}" with the caption "Not confirmed".
- Keep all totals on confirmed actuals only. The feedback is a preview of the draft.
- Handle a trigger that times out, repeats, or fires for a declined payment.
- Use generic lock-screen text by default. Show amounts only with permission.

## Acceptance

- A tap of 42.80 at Cafe Lumen with 100.00 left in Eating out shows "42.80 at Cafe Lumen · 57.20 left in Eating out · Not confirmed". The envelope total stays 100.00 until the user confirms the draft.
- A declined payment that fires the trigger leaves a draft with no effect on totals. Rejecting it in capture review removes it from review.
- A repeated trigger for the same event creates one draft.

## Dependencies, defaults and gates

Drafts come from [F-019](../records/f-019-apple-pay-capture.md) and stay drafts until review in [F-022](../records/f-022-capture-review-and-reconciliation.md). Lines reuse [F-034](../planning/f-034-forecast-daily-allowance.md) and [F-035](../planning/f-035-budget-threshold-alerts.md); delivery uses [F-066](../experience/f-066-reminder-controls.md) with local notifications only. The Transaction trigger has no documented status or field schema and no universal coverage, so each mapping needs runtime evidence; see [platform eligibility](../../automation/platform-capabilities.md). A trigger that times out shows nothing and claims nothing. There is no bank connection. See the [family overview](../../purchase-decisions/README.md), [calculation rules](../../purchase-decisions/calculation-rules.md), [domain model](../../domain-model.md), and [data model](../../data-model.md).
