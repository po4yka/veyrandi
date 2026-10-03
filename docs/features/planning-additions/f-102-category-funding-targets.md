# F-102 — Category funding targets and sinking funds

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Prepare for irregular costs by assigning money over time, with rules for carried amounts.

## Scope

- Set a category target amount, due date, cadence, and contribution schedule.
- Choose full repeat contributions, refill limits, or a required balance by a date.
- Show desired and actual funding, remaining contributions, and shortfalls.
- Keep reserves distinct from savings transfers and linked goals.
- Locally propose funding for selected categories in a visible priority order, using only available cash. Review and confirm before applying; AI consent is unnecessary.

## Acceptance

- For a refill target of 100 with 40 carried forward, the next required contribution is 60; an add-100 target still requests 100.
- Confirming a proposal applies only its reviewed allocations; preview alone changes no balances.
- Invalid inputs or insufficient cash show correction or shortfalls; cancellation or save failure preserves prior allocations.

## Dependencies and decisions

Needs F-030 cycles, F-100 funding, F-040 goals, and F-036 obligations. Decide proposal priority, partial funding, contribution timing, refunds, target edits, and repeat reset rules.
