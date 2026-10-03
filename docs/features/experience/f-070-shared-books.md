# F-070 — Shared books, invitations, and roles

Status: Planned.

## Purpose

Let people collaborate on a selected financial context with explicit authority.

## Scope

- Preview the exact container and permissions before an invitation.
- Support a join flow that preserves each member's private records.
- Define owner, member, edit, delete, invite, and possible read-only rights.
- Show members and support invite revocation, removal, and leaving.
- Explain owner deletion and ownership transfer before either action.

## Acceptance

- A joined member sees only the shared container and the approved actions for their role.
- An expired, revoked, or rejected invitation leaves private data intact and explains why access was not granted.

## Dependencies, defaults and gates

Use owner, administrator, editor and viewer roles with separate invitation/export rights and explicit own/any-record edit scope. Invitations expire and ownership transfer is explicit. E2EE key distribution and CloudKit permission enforcement must pass security tests before sharing. Purchase sharing grants no book access.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
