# F-114 — Optional credit monitoring

Status: Planned.

## Purpose

Plan optional access to externally supplied credit information and changes over time, separate from manually tracked credit-card balances.

## Scope

- Explain eligibility, identity verification, provider recipients, consent, retention, and withdrawal before enrollment.
- Identify score model, reporting source, observation date, range, and refresh state.
- Show report details, score history, and source-supported change alerts with accessible explanations.
- Provide an external correction route without editing the source credit report.
- Keep financial-product offers separate from monitoring consent and derived guidance.

## Acceptance

- A synthetic refreshed report identifies its model and date; a change alert opens the corresponding evidence instead of a manual balance dial.
- Failed identity checks, unavailable reports, or revoked consent cannot display an invented current score or imply improved borrowing eligibility.

## Dependencies, defaults and gates

Model provider-specific dated score/report observations, consent, coverage and user-enabled alerts. Store only required identifiers and support local purge. Native direct enrollment and bureau rights are required per market; no application backend, lending decision or guaranteed score improvement.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
