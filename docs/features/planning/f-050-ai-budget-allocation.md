# F-050 — AI budget allocation suggestions

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Offer editable budget proposals that reduce setup work while leaving allocation decisions with the user.

## Scope

- Request a category allocation for a chosen budget, currency, cycle, and stated context.
- Show suggested amounts, their total, and the explanation beside existing limits.
- Allow per-category edits, rejection, and explicit application of the reviewed proposal.
- State what inputs will be processed and preserve the prior plan until acceptance.

## Acceptance

- Applying an edited suggestion updates only the selected plan and shows the resulting allocation total.
- A timeout, cancellation, invalid amount, or unbalanced response leaves the plan unchanged and offers manual setup.

## Dependencies and decisions

Needs categories, budgets, and the AI consent boundary. Decide processing location, minimum payload, model availability, allowance, rounding validation, and whether history-derived inputs remain local or require separate consent.
