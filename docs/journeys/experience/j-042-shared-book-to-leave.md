# J-042 — Invitation through collaboration and leaving

Status: Planned.

## Goal and linked features

Let two people collaborate in one book while preserving their private data and clear ownership. Linked features: [F-069](../../features/experience/f-069-private-spaces.md), [F-070](../../features/experience/f-070-shared-books.md), [F-071](../../features/experience/f-071-shared-access-boundaries.md), [F-073](../../features/experience/f-073-sync-status-recovery.md), [F-075](../../features/experience/f-075-scoped-data-deletion.md).

## Preconditions

Synthetic actors are an owner with a shared book and a recipient with a private expense. An approved role policy defines the recipient's edit rights.

## Main path

1. The owner creates an invitation that identifies the book and proposed role. The recipient previews it before joining.
2. The recipient adds a shared expense under that role. Both actors inspect the synchronized record and its author.
3. The recipient makes an offline edit, then chooses to leave. Show the effect on access and the unresolved edit before confirmation.
4. Reconnect both actors. The owner opens the shared book; the former member returns to the private book and checks its original expense.

## Result

Leaving does not delete the owner's book or the former member's private record. Shared access ends according to the approved policy, and pending work has a visible resolution.

## Recovery and alternatives

An expired invitation cannot grant access. Revocation while offline shows stale authorization and preserves unresolved work until it can be handled safely. Family purchase access does not join a book.

## Selected defaults and activation gates

Owner, editor and viewer roles ship, because CloudKit can enforce them. Only the owner invites or exports. Administrator and own-record edit scope stay conditional. Invitations expire and ownership transfer is explicit. E2EE key distribution and CloudKit permission enforcement must pass security tests before sharing. Purchase sharing grants no book access.

Follow [F-070](../../features/experience/f-070-shared-books.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
