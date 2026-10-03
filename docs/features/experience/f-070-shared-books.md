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

## Dependencies and decisions

Depends on F-069, F-073, and F-075. Cloud mechanism, invitation transport, role matrix, ownership transfer, and participant limits remain open. Full edit access must not imply invitation rights. Purchase sharing in F-088 does not grant access to any financial book.
