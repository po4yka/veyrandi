# J-053 — User-owned file sync through access loss and recovery

Status: Planned.

## Goal and linked features

Keep local records recoverable while an optional encrypted file synchronizes between authorized devices. Linked features: [F-072](../../features/experience/f-072-local-record-storage.md), [F-073](../../features/experience/f-073-sync-status-recovery.md), [F-074](../../features/experience/f-074-backup-restore.md), [F-115](../../features/experience-additions/f-115-user-owned-encrypted-file-sync.md).

## Preconditions

Synthetic device A contains a private book. Device B has no records. The future storage integration and key policy are approved for the scenario; no provider is chosen by this catalog.

## Main path

1. On device A, review the cloud file contents, storage account, access scope, encryption explanation, and key recovery consequences.
2. Connect the selected storage account and observe the uploaded file's sync state. Authorize device B under the same defined policy.
3. On device B, receive the file and inspect record identities. Make independent offline edits on both devices, then review reconciliation after reconnect.
4. Revoke storage access and continue local work. Reconnect through the authorized recovery path and inspect unresolved changes.

## Result

Both devices display the selected records without duplicate import. Disconnection preserves local data. Successful file transfer is distinct from completed conflict reconciliation or backup retention.

## Recovery and alternatives

A lost key, invalid file, expired token, or conflicting edit shows a recoverable state before any overwrite. No instruction to delete the cloud file is used as a routine retry.

## Decisions

Choose key custody, recovery, file boundaries, conflict handling, supported devices, and storage access rules.
