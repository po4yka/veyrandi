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

## Dependencies and decisions

Depends on F-067, F-077, F-089, and F-090. Account provider, authentication factors, session metadata, recovery, legal requirements, and document handling remain open. Revoking an application session does not revoke bank consent. This plan does not impose identity checks on local-only tracking or select a regulated operation.
