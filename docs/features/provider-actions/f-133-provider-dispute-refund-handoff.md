# F-133 — Payment dispute and refund handoff

Status: Planned.

## Purpose

Plan an inspectable route from an unexpected charge to merchant contact or a provider dispute, without promising a refund.

## Scope

- Start from an actual charge; show its source and reason, related service, duplicates, and existing refund or dispute.
- Let the user prepare evidence and explicitly submit it through the authorized merchant or provider route. Show eligibility limits and the destination before sending.
- Track submitted, needs-information, in-review, resolved, rejected, and unknown states. Record an actual refund only after confirmation and reconcile the feed.

## Acceptance

- Preparing evidence or opening the provider does not mark the charge refunded.
- A confirmed partial refund reduces the remaining amount once and keeps its link to the original charge; a rejected dispute leaves the charge intact.

## Dependencies and decisions

Depends on F-003, F-017, F-022, F-092, and F-130. Conditional future scope needs provider decisions for eligibility, evidence retention, status delivery, deadlines, and refund representation. Urgent card controls use F-132.
