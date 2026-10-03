# F-071 — Shared quotas, owner expiry, and offline access

Status: Planned.

## Purpose

Make collaboration limits predictable without deleting local work.

## Scope

- Show whose entitlement and storage allowance govern a shared container.
- Define member usage attribution for AI, accounts, rules, and other limited actions.
- Show owner expiry, storage-full, removed-member, and paused-sync states.
- Preserve queued changes with a clear disposition when access changes.
- Keep local read access and export consequences explicit.

## Acceptance

- An owner entitlement change displays its effect to affected members without silently deleting existing records.
- An offline edit followed by access revocation is shown as unresolved work; it is neither reported as synced nor silently published.

## Dependencies and decisions

Depends on F-070, F-073, F-076, and F-088. Decide whether expiry pauses synchronization, creation, or another operation; all limit values remain open. Define retention and recovery for pending changes before enabling shared writes.
