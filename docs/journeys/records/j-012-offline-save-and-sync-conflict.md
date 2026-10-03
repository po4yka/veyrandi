# J-012 — Offline save and sync conflict

Status: Planned.

## Goal and linked features

Keep a local record usable and resolve competing edits when optional synchronization resumes. Uses F-001, F-072, F-073, F-069, F-071, and F-089.

## Preconditions

The user opted into a supported sync service for one space. The device is offline. A synthetic account has a 100.00 balance. A second authorized device can edit that space.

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

Choose sync provider, edit authority, and conflict resolution. Local save success and cross-device completion are separate states.
