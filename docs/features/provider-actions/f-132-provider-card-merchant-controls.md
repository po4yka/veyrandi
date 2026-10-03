# F-132 — Provider card and merchant payment controls

Status: Planned.

## Purpose

Plan user-confirmed controls that restrict a provider card or merchant charge. Keep charge blocking separate from ending a service contract.

## Scope

- Show supported freeze/unfreeze, card limits, merchant blocking/unblocking, and virtual-card routes with affected card, merchant, amount scope, and provider status.
- Distinguish reusable and single-use virtual cards. Explain recurring-payment, deposit, refund, and supported-wallet restrictions before selection.
- Confirm scope and hand off authorization to the provider. Keep card details and security codes out of local records, logs, and exports.

## Acceptance

- A confirmed merchant block does not mark the related subscription cancelled or promise that every future charge will be blocked.
- An unknown freeze response stays unknown; the user can reopen the provider and check the current card state.

## Dependencies and decisions

Only supported direct provider APIs or provider-app handoffs are eligible under
[product decisions](../../product-decisions.md). An operator-backend requirement
makes the route unavailable. Provider-native mandates can execute at the provider;
local reminders and device schedules do not execute payments. No provider route
or approval is established by this feature.

Depends on F-060–F-062, F-077, F-089, and F-130. Conditional future scope needs supported direct provider access and separate action confirmation under [integration contracts](../../architecture/integrations.md). The declared affected card/merchant scope must match provider rights. Eligible controls, refresh/status APIs and native handoff require provider evidence. Do not issue cards or infer provider approval.
