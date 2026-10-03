# J-041 — Guest records through account linking

Status: Planned.

## Goal and linked features

Keep guest records intact while the user chooses whether to connect an application account. Linked features: [F-067](../../features/experience/f-067-onboarding-guest.md), [F-069](../../features/experience/f-069-private-spaces.md), [F-072](../../features/experience/f-072-local-record-storage.md), [F-073](../../features/experience/f-073-sync-status-recovery.md).

## Preconditions

A synthetic guest book contains two expenses saved offline. The account destination contains one separate record. None of these records has been reconciled.

## Main path

1. Launch without an account and confirm that both guest expenses are visible after relaunch.
2. Start account linking from setup. Review the recipient, chosen book, source records, and proposed treatment of destination data.
3. Complete sign-in and approve the displayed linking choice. Show reconciliation progress and the resulting record identities.
4. Reconnect after an offline interval, then relaunch. Open the intended book and inspect source ownership and sync status.

## Result

The selected guest records remain identifiable exactly once. The destination record follows the approved linking choice. A successful sign-in does not imply that every record has synchronized.

## Recovery and alternatives

Cancellation or failed sign-in returns to the guest book. A conflicting destination cannot trigger an undisclosed overwrite. Retry resumes the unresolved operation without importing another copy.

## Selected defaults and activation gates

Local use requires no application service account. iCloud linking is optional and later; existing local/cloud spaces remain separate by default. Any merge previews identity collisions and preserves records. Provider identities are separate connections, never a prerequisite for manual tracking.

Follow [F-067](../../features/experience/f-067-onboarding-guest.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
