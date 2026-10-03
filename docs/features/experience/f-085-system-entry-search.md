# F-085 — System entry, queries, and search

Status: Planned.

## Purpose

Expose small approved actions through native system surfaces.

## Scope

- Plan App Shortcuts and Siri entry or queries for available totals, categories, and planned items.
- Consider Control Center, Action Button, app-icon actions, and Back Tap routes.
- Consider Spotlight for records, notes, categories, trips, lists, goals, jobs, and recurring items, with privacy controls.
- Keep preset and prompted fields, currency, and destination space visible.
- Distinguish input shortcuts from screenshot capture and any external AI processing.
- Separate App Shortcuts discovery from donation, Spotlight, visible entity context, and system-model exposure. Minimize private display metadata and withdraw stale entries under F-222/F-230; see [action contracts](../../automation/action-contracts.md).

## Acceptance

- A system action creates the same validated draft or derived answer as its in-app equivalent.
- Unsupported OS, revoked permission, locked data, or missing destination produces a clear failure without a duplicate or wrong-space record.

## Dependencies and decisions

Depends on entry and query contracts, F-068, F-069, F-076, and F-077. Availability, indexing scope, invocation confirmation, duplicate prevention, and OS requirements remain open. No automatic bank connection, backfill, or physical payment coverage is implied by a shortcut.
