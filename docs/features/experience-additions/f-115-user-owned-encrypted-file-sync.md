# F-115 — Encrypted file sync in user-owned storage

Status: In the app.

## Purpose

Let the user control the cloud location of an optionally synchronized encrypted financial file.

## Scope

- Describe local storage, cloud file contents, recipients, encryption, and access controls before connection.
- Show the selected storage account and file sync status separately from application-account sync.
- Support authorized devices, concurrent updates, revoked storage access, and local offline work.
- Explain key recovery, backup differences, and the consequences of losing file or key access.
- Preserve local records when storage access is disconnected; distinguish removal of remote files from disconnection.

## Acceptance

- A synthetic authorized device receives the selected file once and reconciles its records without duplicate ledger entries.
- A missing file, invalid key, expired token, or conflicting update preserves recoverable local data and shows an explicit recovery choice.

## Dependencies, defaults and gates

Use optional iCloud/user-selected file access, encrypt content before transport, and separate local revision, upload and conflict states. Apply the shared E2EE/key-recovery contract. Whole-file conflicts require reviewed resolution; suitability for shared editing must be proven. No generic provider or encryption claim is implied.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
