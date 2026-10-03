# F-119 — Optional identity breach alerts

Status: Planned.

## Purpose

Let the user check selected contact identifiers against externally reported breaches and understand available recovery steps.

## Scope

- Explain the provider, selected email address or phone number, purpose, retention, and consent before checking.
- Show matching breach evidence, source date, affected identifier, and known limitations.
- Distinguish a reported breach match from a suspicious transaction, verified identity theft, or a compromised application session.
- Offer source-appropriate recovery guidance and external account-security routes.
- Support monitoring withdrawal without collecting passwords or authentication codes.

## Acceptance

- A synthetic match identifies its evidence and the affected contact; the user can review it without altering financial records.
- No match, unavailable service, or revoked consent cannot imply that an identity or account is safe from all compromise.

## Dependencies, defaults and gates

Model consented provider observations, identifier-verification references and opt-in alerts. Minimize identifiers and support purge/revocation. Regional rights, permitted native direct access, refresh limits and costs require evidence. No backend, hidden identity lookup or automatic account action.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
