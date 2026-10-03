# F-167 — Optional periodic AI financial reviews

Status: Planned.

## Purpose

Offer recurring financial summaries under a bounded, revocable analysis policy.

## Scope

- Select cadence, scope, processing route, recipient policy, cost allowance, and notification privacy before enabling reviews.
- Review trends and relevant changes from a fixed cutoff; label incomplete periods and separate observations from suggestions.
- Use a valid allowed processing route when system execution permits. Never change to a paid or external route because local processing is unavailable.
- Support pause, revoke, missed-run status, and manual generation; avoid duplicate reviews after relaunch or repeated delivery.

## Acceptance

- A denied notification permission leaves completed reviews in the app; scheduled status does not claim actual generation or delivery.
- Expired consent, credentials, book access, or a cost allowance blocks the run with a reason and makes no unauthorized request.

## Dependencies and decisions

Uses F-066, F-076, F-160–F-166, and F-195. Decide iOS scheduling, run identity, cutoff, limits, and missed-review policy. Background generation is conditional on platform support, not guaranteed. No email or external delivery is implied.
