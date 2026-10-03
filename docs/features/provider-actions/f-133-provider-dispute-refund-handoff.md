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

Only supported direct provider APIs or provider-app handoffs are eligible under
[product decisions](../../product-decisions.md). An operator-backend requirement
makes the route unavailable. Provider-native mandates can execute at the provider;
local reminders and device schedules do not execute payments. No provider route
or approval is established by this feature.

Depends on F-003, F-017, F-022, F-092, and F-130. Linked refunds follow [domain rules](../../domain-model.md) and accepted financial dates; expected refunds do not increase available money. Protected evidence is explicitly selected for submission. Provider eligibility, retained external evidence policy, status delivery and deadlines require live evidence. Urgent card controls use F-132.
