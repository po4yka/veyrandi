# F-072 — Local storage and offline work

Status: In the app.

## Purpose

Keep approved financial actions usable when a network service is unavailable.

## Scope

- Save records and relevant settings locally with clear ownership.
- Separate persisted values from view state and derived reports.
- Support offline read, edit, and creation for the approved local flows.
- Handle storage errors before presenting a save as complete.
- Keep credentials and private financial values out of logs.

## Acceptance

- A saved local record remains available after relaunch while offline.
- A failed write preserves the draft and states that the record was not saved; it does not change displayed account totals.

## Dependencies, defaults and gates

Use the domain/data contracts and protected durable records, drafts and attachments. Verify the local persistence candidate with atomic commits, replay, failure and relaunch tests. Follow security retention/backup rules. No schema migration, legacy decoder or local-data deletion is authorized.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
