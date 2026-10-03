# F-117 — Future browser access

Status: Planned.

## Purpose

Describe future access from a desktop browser, distinct from the planned native desktop companion.

## Scope

- Plan responsive views for authorized records, budgets, services, and reports on a larger screen.
- Keep book selection, currency, source status, and permission boundaries consistent with the mobile application.
- Support keyboard navigation, accessible forms, and clear session expiry.
- Show capability differences, stale data, connection failures, and unsupported actions before use.
- Plan sign-out and private-screen behavior on a shared computer.

## Acceptance

- A synthetic authorized session opens the selected book and shows the same dated report basis as mobile without granting other books access.
- An expired session or unsupported operation cannot silently save changes or reveal financial content after sign-out.

## Dependencies, defaults and gates

Keep browser access as a conditional future feature. It needs a backend-free protected device/user-provider mechanism, E2EE key access, explicit scope and cache/session clearing. If no mechanism meets this contract, show unavailable; do not introduce an application backend or deploy a web service.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
