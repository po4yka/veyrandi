# F-069 — Private spaces and book switching

Status: Planned.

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

## Dependencies and decisions

Depends on core record ownership, F-072, and F-073. Decide the minimum private container, cross-space transfers, switching navigation, and quota rules. Sharing is governed by F-070, not inferred from the presence of multiple spaces.
