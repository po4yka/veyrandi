# F-068 — Setup guides and troubleshooting

Status: Planned.

## Purpose

Make optional system integrations understandable and testable by the user.

## Scope

- Provide contextual guides for shortcuts, Wallet capture, reminders, cloud sync, and backups.
- Show eligible OS and hardware requirements for each integration.
- Explain supported payment surfaces and gaps in automatic capture.
- Offer a safe test or preview with synthetic input.
- Identify missing permissions, fields, destinations, and conflicting automations.
- Plan opt-in subscription setup assistance with an explicit privacy boundary; its detection mechanism remains undecided.

## Acceptance

- A setup guide names its destination space and gives an observable completion check.
- When an integration is unavailable, the guide explains the missing prerequisite and offers a usable manual path.

## Dependencies and decisions

Depends on F-066, F-073, F-084, F-085, and capture contracts. Decide guide delivery, in-app help, and floating setup-video overlays. A setup success must not claim bank coverage, historical backfill, or a real payment test that did not occur. Setup assistance does not assume bank linking.
