# F-058 — Habit savings and weekend plans

Status: Built. The habit targets, results, streak, and pauses, the weekend budget, and its Live Activity work in the app.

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

## Built scope

- The weekend window page starts and ends a Live Activity. It shows "Weekend budget" and the dates, with or without a budget, and no name or amounts ([widgets](../../design/spec/16-widgets.md)). It ends when the window ends or is archived, and an app lock ends it. When Live Activities are off, the page says so.

## Dependencies and decisions

Needs budgets, event dates, and system surfaces. Decide weekend definition, streak rules, pause behavior, and comparison baseline. A confirmed transfer or funding allocation is required to count estimated savings toward a goal; an avoided-cost estimate alone never does. Not-spent estimates for a single purchase belong to [F-262](../purchase-decisions/f-262-decision-outcomes.md), and no-spend or capped periods belong to [F-266](../purchase-decisions/f-266-no-spend-challenges.md).
