# F-067 — Onboarding, guest use, and account linking

Status: In the app.

## Purpose

Let the user reach a complete first flow before optional service setup.

## Scope

- Offer guided entry for the first account, currency, and selected financial task.
- Allow a local guest path when the approved storage design supports it.
- Make budget setup and cloud setup optional steps with clear consequences.
- Explain exceptions when guest actions still use purchases or external AI.
- Provide an explicit account-link flow with a preview of the data destination.

## Acceptance

- A user can skip optional setup and complete the approved local entry flow.
- A failed or cancelled account link keeps the local data accessible and does not create duplicate books.

## Dependencies, defaults and gates

Local use requires no application service account. iCloud linking is optional and later; existing local/cloud spaces remain separate by default. Any merge previews identity collisions and preserves records. Provider identities are separate connections, never a prerequisite for manual tracking.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
