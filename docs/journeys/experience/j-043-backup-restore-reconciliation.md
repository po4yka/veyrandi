# J-043 — Backup restore through derived-view reconciliation

Status: Planned.

## Goal and linked features

Restore a selected snapshot with a clear effect on records, pending changes, and derived views. Linked features: [F-073](../../features/experience/f-073-sync-status-recovery.md), [F-074](../../features/experience/f-074-backup-restore.md), [F-075](../../features/experience/f-075-scoped-data-deletion.md), [F-079](../../features/experience/f-079-dashboard-blocks.md), [F-084](../../features/experience/f-084-home-lock-widgets.md).

## Preconditions

Synthetic data contains a private book, a valid current-format snapshot, a later expense, and a queued edit. A reminder and widget refer to this book.

## Main path

1. Open restore and review snapshot date, included record types, attachments, target book, and affected current data.
2. Inspect the proposed treatment of the later expense and queued edit. Confirm only after those effects are visible.
3. Apply the selected snapshot and show restoration progress separately from subsequent synchronization.
4. Reconcile pending changes under the approved policy. Relaunch and inspect records, dashboard totals, upcoming reminders, and the widget's dated source.

## Result

The restored record set matches the approved preview. Derived views use the reconciled data or clearly show that refresh is pending; restoration is not mistaken for completed cloud delivery.

## Recovery and alternatives

A corrupt snapshot or invalid key is rejected before mutation. Interrupted work remains recoverable. Shared-book restore requires defined authority and cannot silently change other members' data.

## Selected defaults and activation gates

Export complete current-format encrypted snapshots with selected spaces, records, attachments and settings. Restore creates a separate space by default; replacement/merge requires preview and authority. Automatic backup is opt-in. Shared restore cannot silently delete another member's work. Apply the security retention contract.

Follow [F-074](../../features/experience/f-074-backup-restore.md) and the
[product baseline](../../product-decisions.md). Synthetic steps are acceptance
inputs; conditional provider/security routes need observed evidence.
