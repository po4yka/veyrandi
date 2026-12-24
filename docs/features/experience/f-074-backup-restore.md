# F-074 — Backups and scoped restore

Status: In the app.

## Purpose

Give the user a clear recovery path with known coverage and consequences.

## Scope

- Create user-controlled snapshots of approved records, settings, and attachments.
- Show snapshot time, covered containers, validation state, and destination.
- Offer a restore preview before replacing local or shared contents.
- Separate local snapshots from cloud synchronization.
- Explain how restore affects members, queued changes, and current records.

## Acceptance

- A valid snapshot restores the declared contents and reports anything outside its coverage.
- A damaged or incompatible current-format file is rejected before mutation; cancellation of restore leaves existing data intact.

## Dependencies, defaults and gates

Export complete current-format encrypted snapshots with selected spaces, records, attachments and settings. Restore creates a separate space by default; replacement/merge requires preview and authority. Automatic backup is opt-in. Shared restore cannot silently delete another member's work. Apply the security retention contract.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
