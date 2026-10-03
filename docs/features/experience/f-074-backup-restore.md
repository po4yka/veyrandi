# F-074 — Backups and scoped restore

Status: Planned.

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

## Dependencies and decisions

Depends on F-072, F-073, F-075, and export contracts. Decide automatic backup timing, retention, encryption, current-format validation, and shared restore authority. Historical unreleased formats need no compatibility path. Restoring a local backup must not silently delete another member's shared data.
