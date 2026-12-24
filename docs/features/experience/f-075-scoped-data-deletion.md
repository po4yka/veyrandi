# F-075 — Scoped data deletion

Status: In the app.

## Purpose

Make record and account deletion precise across local and shared storage.

## Scope

- Separate deleting a record, leaving a space, deleting an owned space, and deleting service data.
- Preview affected records, attachments, backups, devices, and members.
- Require explicit confirmation for irreversible deletion.
- Expose whether cloud deletion is pending and what local removal covers.
- Explain that uninstalling the app does not establish cloud or provider deletion.

## Acceptance

- Leaving a shared space removes access without deleting another member's source records.
- A failed cloud deletion shows its pending scope and retry path; it does not report complete deletion or erase unrelated containers.

## Dependencies, defaults and gates

Use 30-day trash for financial records and grouped linked effects, excluding them from live totals immediately. Restore and permanent purge enforce authority and reference integrity. Explain copies in independent backups/exports and later sync propagation. This catalog does not authorize deleting existing user data.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
