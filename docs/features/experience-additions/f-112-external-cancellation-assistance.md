# F-112 — External service cancellation assistance

Status: In the app.

## Purpose

Help the user request cancellation of an eligible external service and understand whether the request has completed.

## Scope

- Show service eligibility, request recipient, required information, and available manual instructions.
- Require explicit authorization before a request leaves the application.
- Track submitted, information-required, pending, completed, rejected, and withdrawn request states with evidence.
- Separate contract cancellation, merchant payment blocking, and the local tracking state.
- Show effective dates and a follow-up path when a later charge appears; a request receipt is not completion.

## Acceptance

- A synthetic accepted request remains pending until a provider confirmation identifies the service and effective date.
- Unsupported services, failed handoffs, and additional-information requests preserve tracking data and offer a manual provider path without claiming cancellation.

## Dependencies, defaults and gates

Store request identity, scope, evidence, approval, status and follow-up independently from subscription state. Enable only a supported direct user/provider flow with regional rights and credential safeguards. A provider unable to work without an application backend stays unavailable. Completion needs provider evidence.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
