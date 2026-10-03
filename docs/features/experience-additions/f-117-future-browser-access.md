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

## Dependencies and decisions

Depends on F-069, F-073, F-082, and F-116. Browser support, server architecture, offline scope, feature parity, session lifetime, and release order remain open. This catalog adds no web application, deployment, production dependency, or new Apple target.
