# F-067 — Onboarding, guest use, and account linking

Status: Planned.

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

## Dependencies and decisions

Depends on F-069, F-072, F-073, and F-088. Whether a separate service account exists remains open. Decide identity provider, guest recovery, and merge strategy before linking. This plan does not add credentials, a cloud service, or a sign-in requirement.
