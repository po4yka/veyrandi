# Design

## Context
See proposal.md. Existing Settings exposes fixed sync/restore fixtures and deletion flags. The session ledger and feature stores provide meaningful local values; source contracts distinguish local commit, transport acknowledgement, device receipt, restore and current authorization.

## Goals / Non-Goals
Connect positive and recovery states without changing native UI or making a real external request. Preserve the existing Settings routes and approved visual system. No cryptographic or durable-storage acceptance is claimed.

## Decisions
Use a scoped recovery workspace linked from Sync and backup. Keep stable request/attempt/receipt identity, expected access and record versions. An outbox acknowledgement does not mean a second device received content. Unknown outcomes resolve their original receipt before retry. Storage-full, protected data, account/key loss, background limits and revocation retain local data and unresolved work.

Capture all ten canonical archive families with explicit selected books, records, settings, attachments, drafts and declared exclusions. Exclude credentials, device grants, replica/conflict checkpoints, provider authorization and publisher observations. Preserve accepted calculation/fact evidence and operation history. Current-format snapshots are immutable. Restore into a separate private book by default, remapping scoped identities and links. Replacement preserves current data in a separate recoverable copy and rechecks owner/access/version authority; shared members keep current roles. Restored cloud consents, automation profiles and entitlements never become active authority. Readable reports, sync and backups remain separate.

Retain independent local removal, cloud deletion and provider deletion receipts. Preview scope and independent copies. Only the owner can delete a book; leaving removes access, not another member's records. Unknown remote deletion resolves before retry. Do not equate uninstall, disconnect or lost keys with deletion.

Use a clearly synthetic offer catalog with subscription/prepaid/lifetime/support examples, terms, optional Family Sharing and independent payer/quota metadata. Only a verified matching receipt grants capability; pending, cancelled, failed, unknown, grace, expired, refunded and revoked states are explicit. Restore purchases uses a separate verification request, not archive restore or book membership. Expiry preserves local read/write/export and queued work; only the named paid action pauses. Products/prices/limits remain unapproved examples.

## Public tests and expectations
Drive real controls through mockup_runtime.cjs. First slice: local EUR 1,000.00 minus an offline EUR 8.00 expense remains EUR 992.00 through storage-full/deferred/unknown upload, original receipt lookup and duplicate device receipt; one expense exists. Backup/restore: immutable snapshot at EUR 992.00, later EUR 3.00 expense gives EUR 989.00, new-space restore returns EUR 992.00 and leaves source EUR 989.00. Replacement keeps the later source in a separate recovery copy. Invalid format/key/coverage, interruption before commit and stale authority change no accepted data. Purchase restoration changes only verified rights, never balances or membership.

## Risks / Trade-offs
Session adapters demonstrate data and review semantics, not disk durability, secure files, remote rights or StoreKit. Browser event tests cannot prove layout or native accessibility. Inspect representative phone/iPad, EN/RU, large text, hidden and failure renders. Keep all unrelated work intact. Pre-release formats change directly; no migration or compatibility layer is added.
