# F-058 — Habit savings and weekend plans

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Help the user compare an intentional spending habit with recorded behavior while labeling avoided costs as estimates.

## Scope

- Create a habit-reduction target with a baseline cost, frequency, and start date.
- Show recorded activity, estimated avoided spending, and an explainable streak.
- Create a weekend spending window with a budget and optional Live Activity, including Dynamic Island presentation where supported.
- Allow paused targets, corrected entries, and neutral progress without altering account balances.

## Acceptance

- A correction updates the streak and avoided-cost estimate but does not create income or savings cash automatically.
- A missing baseline or inconsistent event date prevents an unsupported saving claim; disabled activities retain an in-app view.

## Dependencies and decisions

Needs budgets, event dates, and system surfaces. Decide weekend definition, streak rules, pause behavior, and comparison baseline. A confirmed transfer or funding allocation is required to count estimated savings toward a goal; an avoided-cost estimate alone never does. Not-spent estimates for a single purchase belong to [F-262](../purchase-decisions/f-262-decision-outcomes.md), and no-spend or capped periods belong to [F-266](../purchase-decisions/f-266-no-spend-challenges.md).
