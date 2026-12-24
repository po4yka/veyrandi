# F-200 — Dedicated planned spending screen

Status: In the app.

## Purpose

Keep intended purchases and future costs together in a dedicated screen with clear scope and next actions.

## Scope

- Provide one full screen, reachable from primary navigation, with All, Purchases, and Expenses views.
- Show title, target amount or range, target date/window, priority, plan status, funding, and next milestone. Search and filter by type, status, date, category, and book.
- Separate estimated cost, assigned funding, paid amounts, and remaining cash need. Preserve currency and scope; incompatible currencies cannot form one unlabeled sum.
- Open a plan detail, create either type, and inspect archived plans. Reuse common privacy, accessibility, and offline controls.

## Acceptance

- An empty view offers both creation paths; a filter with no results offers a clear-filter action.
- Planned totals do not change account balances. Missing rates, stale data, and denied shared access show qualified or unavailable totals.

## Dependencies and decisions

Uses F-013, F-069–F-073, F-077, F-081–F-083, and F-201–F-207. Primary navigation placement, default filters, and sorting require the screen implementation specification.
