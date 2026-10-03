# F-112 — External service cancellation assistance

Status: Planned.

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

## Dependencies and decisions

Depends on F-062, F-111, and F-116. Provider, regions, eligible services, credential handling, support authority, and follow-up responsibilities remain open. This is future assistance planning; no cancellation operator or licensed financial service is selected.
