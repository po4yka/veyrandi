# F-190 — Secure user-owned API profiles

Status: Implemented without live-key checks (change `add-byok-cloud-ai`, in Git history).

## Purpose

Connect a personal API account with credentials separate from financial records, spaces, and purchases.

## Scope

- Create named profiles for OpenAI, Anthropic, and OpenRouter with masked credentials, account context, and validation time.
- Store secrets in device Keychain with cloud synchronization disabled; exclude them from exports, backups of app data, prompts, URLs, diagnostics, and shared books.
- Validate through a bounded account or model read after explicit user action, without financial context or paid generation.
- Support replacement, rotation, local removal, and instructions for provider-side revocation; distinguish these operations.
- Show missing, rejected, expired, locked-device, and offline validation states without exposing response bodies that contain secrets.

## Acceptance

- A rejected replacement leaves the previous valid profile available and never displays either full credential.
- Removing a profile stops new requests and removes its local secret; the screen does not claim provider-side revocation or deletion of remote content.
- Restoring app data on another device requires credential setup again and does not silently enable scheduled requests.

## Dependencies and decisions

Depends on F-076, F-160, F-166, and F-191 through F-195. The accepted architecture excludes an operator proxy. Native BYOK requires provider-guidance and security review for each direct route; unsupported routes remain unavailable. Keychain access class, user-presence checks, and background access remain open. Never distribute a publisher API key in the app.
