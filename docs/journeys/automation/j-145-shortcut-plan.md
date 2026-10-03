# J-145 — Create a purchase plan through a shortcut

Status: Planned.

## Goal and linked features

Create a purchase plan through a shortcut. Features: F-235, F-201, F-202, F-203, F-205, F-220, F-232.

## Preconditions

The user supplies a synthetic item or event, explicit destination, currency, and estimate or unresolved-price state.

## Main path

1. Choose create purchase or expense plan and enter typed intention fields.
2. Inspect its proposed target, deadline, source, and separate funding state.
3. Confirm creation and receive a plan entity for a follow-up query or impact scenario.
4. Open the plan in the app and review future payments through their owning flows.

## Result

One intention is created without an order, payment, or account-balance change.

## Recovery and alternatives

Missing estimates remain unresolved. A stale destination blocks saving; a retried action resolves operation identity. Generated proposals require review.

## Decisions

Plans use typed recoverable drafts and reviewed commands under [domain rules](../../domain-model.md). Stable accessible entity IDs and explicit destination govern writes; generated input cannot select or confirm itself. Supported action parameters and review surfaces need runtime evidence.
