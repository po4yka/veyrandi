# F-111 — Recurring charge and price review

Status: In the app.

## Purpose

Help the user inspect unexpected service charges without treating a detection result as proof of an error or fraud.

## Scope

- Compare observed charges with the tracked service amount, interval, and effective price history.
- Identify possible duplicate, unwanted, changed-price, and post-cancellation charges for review.
- Show source records, settlement state, currency, comparison basis, and detection uncertainty.
- Allow the user to mark expected, correct a link, record an issue, or follow an external assistance path.
- Keep reviewed status separate from transaction edits, contract cancellation, and payment blocking.

## Acceptance

- Two synthetic settled charges for one billing period appear with their evidence and can be marked expected without changing totals.
- An authorization hold, reversed charge, missing feed, or currency conversion cannot be presented as a confirmed duplicate without qualification.

## Dependencies, defaults and gates

Compare charges with the effective dated contract and recent accepted pattern; show variable amounts and source conflicts. Thresholds are user-adjustable and alerts opt-in. Preserve dismissed/resolved issues until deletion. No automatic refund, dispute or merchant action follows from an alert.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
