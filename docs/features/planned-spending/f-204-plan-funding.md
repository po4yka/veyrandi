# F-204 — Plan funding and shared reservations

Status: In the app.

## Purpose

Show what money is assigned to a plan without creating another account balance or reserving the same cash twice.

## Scope

- Link a plan to existing savings goals or funded categories; display desired amount, actual assignment, remaining need, and optional contribution schedule.
- Use one allocation identity across plan, goal, and budget views. Shared goal funding is apportioned explicitly across plans, never assumed available in full to each.
- Keep future earnings, credit limits, and uncertain refunds outside actual funded cash. Funding is a planning allocation, not a bank transfer or expense.
- Review reassignment, priority changes, partial funding, release on cancellation, and source edits through existing owners.

## Acceptance

- With 500 eligible cash and 300 already assigned, a new 250 reservation shows a 50 shortage; it cannot claim 250 is funded.
- A goal showing 300 assigned to a plan contributes 300 once across all views. Failed allocation saves preserve prior funding.

## Dependencies and decisions

Plans, goals and envelopes share one target/allocation identity. Pooled backing is default; optional account-unit backing is explicit. Priority and partial funding are visible. Actual coverage consumes assignments once; unused protected reservations require reviewed release. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
