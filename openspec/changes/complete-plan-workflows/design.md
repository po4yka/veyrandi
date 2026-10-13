# Design

## Context

See proposal.md. PS, OCC, FUND and the session ledger already own plans, stages, estimates, allocations and deposits. The requested journeys must extend those records rather than build a second financial model.

## Goals / Non-Goals

Preserve the existing root composition and native-style grouped forms. Use one current book per route and retained assumption snapshots. Native reminders, persistence, purchase execution and AI provider execution stay outside this HTML change.

## Decisions

- Extend the existing Plans page and menus with search, filters and archive. The book filter describes the active space; use the existing space switcher to change books. Never combine foreign collections.
- Add one bounded plan-workflow lane. Reuse native-style fields, P1 draft ownership and one session write, with reviewed generation and idempotency. Keep new controls with their owner record rather than exposing payload editors.
- Keep lifecycle, booking, fulfilment, stage waivers and ordered milestones independent. Completion reads current actuals and selected required facts. Archive is visibility. Cancellation can release only unused assignments; consumed allocation and deposits stay linked.
- Scenarios retain dated input assumptions and source generation. Project received balances, receipts and current obligations once; show uncertainty and floor breaches. Funding is not cash. Applying scenario dates/estimate/priority or a candidate option uses a separate review.
- Options own typed costs and horizons. Align comparison explicitly, include chosen kinds once, retain unknown coverage and chosen earnings basis. A choice changes estimates, never actuals or purchase execution.
- Preserve tokens, embedded assets and existing motion. Search/filter references from two products support separate text search and status filters. 60fps is unavailable; no unique motion is introduced.

## Risks / Trade-offs

- Shared funding and paid stages: preserve existing Core meanings and independent numeric regressions.
- A corrected/trash actual can invalidate completion or a snapshot: current reads and stale markers disclose the change.
- The artifact has a fixed synthetic cutoff and in-memory stores: browser and Node checks do not prove native financial arithmetic or durability.
- Large self-contained file: add one bounded lane with small hooks; leave embedded font/icon/animation copies unchanged.

No migration or compatibility layer is introduced.
