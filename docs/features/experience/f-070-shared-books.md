# F-070 — Shared books, invitations, and roles

Status: In the app. Test doubles check the application boundary; CloudKit sharing between two live accounts is not observed.

## Purpose

Let people collaborate on a selected financial context with explicit authority.

## Scope

- Preview the exact container and permissions before an invitation.
- Support a join flow that preserves each member's private records.
- Define owner, member, edit, delete, invite, and possible read-only rights.
- Show members and support invite revocation, removal, and leaving.
- Join one device with one invitation. The owner can invite another device of a member.
- Explain owner deletion and ownership transfer before either action.

## Acceptance

- A joined member sees only the shared container and the approved actions for their role.
- An expired, revoked, or rejected invitation leaves private data intact and explains why access was not granted.

## Dependencies, defaults and gates

Owner, editor and viewer roles ship, because CloudKit can enforce them. Only the owner invites or exports. Administrator and own-record edit scope stay conditional: see [the selected design](../../architecture/security-and-recovery.md#selected-shared-book-design). Invitations expire and ownership transfer is explicit. E2EE key distribution and CloudKit permission enforcement must pass security tests before sharing. Purchase sharing grants no book access.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
