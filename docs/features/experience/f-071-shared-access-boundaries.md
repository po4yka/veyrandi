# F-071 — Shared quotas, owner expiry, and offline access

Status: In the app. Test doubles check the application boundary; CloudKit sharing between two live accounts is not observed.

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

## Dependencies, defaults and gates

Expiry preserves financial records, local read/export and pending drafts; paid service creation can pause with a visible reason. Removed-member work becomes unresolved and cannot publish under stale authority. Limits and paid offers require actual configuration before enablement, independent of membership.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
