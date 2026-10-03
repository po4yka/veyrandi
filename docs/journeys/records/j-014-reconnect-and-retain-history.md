# J-014 — Reconnect and retain history

Status: Planned.

## Goal and linked features

Restore expired access, review history continuity, and later revoke the connection without losing accepted records. Uses F-091, F-090, F-022, F-075, and F-089.

## Preconditions

A synthetic connected account has accepted history through September 30 and now shows expired access. A replacement connection may return an overlapping period and a different source account identifier.

## Main path

1. Open the connection error and inspect the last successful refresh and required action.
2. Renew authorization or connect the supported replacement service. Select the intended source account.
3. Preview the existing and returned history with an October 1 cutover. Inspect overlap candidates and possible gaps.
4. Accept the reviewed account-history combination. Inspect records and refresh status. Preview reversal if the cutover is incorrect.
5. Choose Unlink. Inspect the distinction between revoking access and separately deleting accepted records, then revoke access while retaining history.

## Result

The selected history remains available after access is revoked. Future refresh is disabled. Reviewed overlap choices prevent unexplained double counting and remain reversible under the selected policy.

## Recovery and alternatives

Failed reauthorization keeps the old history and its stale status. Cancellation preserves both histories. An uncertain gap offers manual or file recovery. Deletion requires a separate scope confirmation.

## Decisions

Choose source identity, provider replacement, cutover, revocation confirmation, and reversal behavior.
