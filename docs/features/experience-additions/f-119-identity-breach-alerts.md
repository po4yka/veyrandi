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

## Dependencies and decisions

Depends on F-089, F-116, and privacy controls. Provider, identifier verification, breach coverage, refresh policy, paid access, retention, and guidance responsibility remain open. This plan authorizes no identity lookup, credential storage, or automatic change to an external account.
