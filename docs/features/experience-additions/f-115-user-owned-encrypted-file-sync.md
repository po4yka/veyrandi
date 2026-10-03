# F-115 — Encrypted file sync in user-owned storage

Status: Planned.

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

## Dependencies and decisions

Depends on F-072 through F-075. Storage providers, file scope, key custody, device authorization, conflict policy, and shared-book suitability remain open. No encryption algorithm, provider, or end-to-end security claim is selected.
