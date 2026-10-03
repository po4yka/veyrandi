# F-089 — Permissions and service status

Status: Planned.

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

## Dependencies and decisions

Depends on F-063, F-066, F-073, F-076, and F-078. Decide approximate-location currency suggestions, external lookup consent, timeout rules, and permission prompts. Review usage descriptions, entitlements, privacy manifests, and required-reason APIs before implementation; the initial shell has no such data flows.
