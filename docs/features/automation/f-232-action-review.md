# F-232 — Action review and interactive results

Status: Planned.

## Purpose

Show enough information to approve a finance action without mutating data while rendering results.

## Scope

- Provide dialogs, reviewable results, and supported interactive snippets with amount, currency, account, book, source, and outcome.
- Keep snippet rendering and refresh read-only; explicit buttons invoke the validated write action separately.
- Protect hidden amounts and inaccessible entities; give equivalent in-app review, VoiceOver, and large-text controls.
- Use cancellation and rejection as no-write results. A system run confirmation does not approve a changed payload or destination.

## Acceptance

- Repeated snippet rendering cannot create repeated records.
- A review displays the actual proposed input; confirming one draft cannot commit another or a revoked book.

## Dependencies and decisions

Uses F-021, F-022, F-077, F-082, F-220, F-223, F-230. Decide confirmation granularity, permitted deterministic unattended policy, and each surface's availability. See [automation contracts](../../automation/action-contracts.md) and [platform eligibility](../../automation/platform-capabilities.md).
