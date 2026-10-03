# F-116 — External identity and account sessions

Status: Planned.

## Purpose

Plan external identity and remote access controls, separate from the device's application lock.

## Scope

- Explain verification purpose, recipient, required information, retention, and alternatives.
- Support provider-hosted verification and show pending, failed, expired, and completed states.
- Plan remote sign-in protection, session visibility, explicit revocation, and lost-factor recovery where supported.
- Distinguish application sign-in, bank consent, service verification, and local biometric unlock.
- Keep identity documents, credentials, and authentication codes out of general records and diagnostics.

## Acceptance

- A synthetic verification result enables only its authorized service; local financial tracking remains accessible under its own rules.
- Failed verification or session revocation cannot remove ledger data, grant another service permission, or show pending revocation as confirmed.

## Dependencies, defaults and gates

Local tracking has no mandatory external identity. Each user provider connection owns its authentication, consent, session metadata and revocation. Retain minimum references rather than identity documents by default. Direct native access and provider requirements are gates. App session revocation does not revoke bank consent.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
