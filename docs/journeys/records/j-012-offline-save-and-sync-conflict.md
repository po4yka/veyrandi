# J-012 — Offline save and sync conflict

Status: Planned.

## Goal and linked features

Keep a local record usable and resolve competing edits when optional synchronization resumes. Uses F-001, F-072, F-073, F-069, F-071, and F-089.

## Preconditions

In a later sync slice, the user opted into supported end-to-end encrypted iCloud sync for one space and authorized both devices. The device is offline. A synthetic account has a 100.00 balance. A second authorized device can edit that space.

## Main path

1. Create and save a 10.00 expense offline. Check the 90.00 local balance and pending sync state.
2. Close and reopen the app. Verify that the expense remains available locally.
3. On the first device, edit the amount to 12.00. Use a competing 11.00 edit from the second device as the conflict case.
4. Restore the connection and inspect upload, download, and conflict status.
5. Compare both edits, select the 12.00 value under the authorized resolution policy, and inspect synchronization completion.

## Result

One expense remains with the accepted 12.00 amount and an 88.00 account balance. Both competing values were recoverable until resolution. Duplicate delivery did not create another payment.

## Recovery and alternatives

Unavailable service, full storage, or revoked access keeps the local record and clearly marks unsent work. Manual retry does not erase the competing edit.

## Decisions

Sync is a later optional iCloud phase with application-layer end-to-end encryption. Same-record competing financial revisions require review; unrelated edits may merge only under the documented integrity contract. Local save and cross-device completion remain separate states. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
