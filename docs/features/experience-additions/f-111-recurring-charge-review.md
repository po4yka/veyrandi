# F-111 — Recurring charge and price review

Status: Planned.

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

## Dependencies and decisions

Depends on F-062, F-110, and transaction provenance. Comparison windows, variable charges, alert thresholds, and issue retention remain open. No automatic refund, dispute, or merchant restriction is authorized.
