# F-086 — Future Watch companion

Status: Planned.

## Purpose

Plan a small wrist-based financial task after the iOS data and interaction contracts are stable.

## Scope

- Consider quick expense/subcategory entry, selected balances, budget status, and upcoming events.
- Plan complication content with date, currency, and stale-state meaning.
- Define phone-connected and disconnected behavior.
- Keep sensitive values protected on a locked device.
- Reuse approved portable rules while designing native watch interactions.

## Acceptance

- A future companion task produces the same validated result as the matching iOS flow.
- A disconnected or unavailable phone shows pending or stale state and cannot report an unsent entry as synchronized.

## Dependencies and decisions

Depends on selected iOS features, F-073, F-077, F-082, and F-085. Scope, input methods, sync transport, complication refresh, and deployment access remain open. This is future planning only: no watchOS target, capability, signing setup, or runtime support is added or approved by this document.
