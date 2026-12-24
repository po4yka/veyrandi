# F-068 — Setup guides and troubleshooting

Status: In the app.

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

## Dependencies, defaults and gates

Provide contextual offline instructions, checklists and optional accessible media. Setup checks describe actual permissions and test results. A guide does not claim bank coverage or payment success. Remote help/media routes require opt-in and direct-service feasibility.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
