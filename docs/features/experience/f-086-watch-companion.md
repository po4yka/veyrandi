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

## Dependencies, defaults and gates

Later watch scope includes protected quick capture, reminders and scoped summaries with explicit pending state. Reuse shared business contracts and encrypted authorized transport. Refresh/input/signing support remains a platform gate; no watchOS target is added by documentation.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
