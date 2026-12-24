# F-069 — Private spaces and book switching

Status: In the app.

## Purpose

Keep separate financial contexts understandable and private by default.

## Scope

- Create named spaces for personal, household, travel, or other selected contexts.
- Scope accounts, categories, tags, budgets, services, and records to their container.
- Show the active space during entry, search, reporting, and automation setup.
- Offer visible switching and an optional quick-switch action.
- Define the handling of personal space when another shared book is opened.

## Acceptance

- Switching spaces changes the visible records and entry destination without mixing totals.
- An offline rename or switch preserves records; an unavailable space shows a recovery path instead of creating an empty duplicate.

## Dependencies, defaults and gates

Create one private space at setup; each owns financial objects. Person-specific dashboard and appearance preferences stay separate. Cross-space transfers require rights over both sides and a reviewed relation-preserving command. Space changes preserve drafts in their original scope.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
