# F-089 — Permissions and service status

Status: In the app.

## Purpose

Show what each optional service needs and let the user control its access.

## Scope

- Request camera, photos, speech, microphone, notifications, or location only at the relevant action.
- Expose current permission, sync, AI, brand-lookup, and rate-service states.
- Explain purpose, recipient, retention, and scope before a network operation.
- Offer manual alternatives and links to system settings when appropriate.
- Keep protected-resource declarations aligned with actual behavior.

## Acceptance

- A denied or revoked permission explains the affected action while unrelated local features remain usable.
- An unavailable network service shows a recoverable state and never substitutes guessed private data or claims success.

## Dependencies, defaults and gates

Request each permission at its use point and preserve alternatives after denial. Location-based currency suggestions are optional and never overwrite a chosen currency. External lookups are opt-in with bounded requests. Review privacy manifests and usage descriptions against actual implemented flows.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
