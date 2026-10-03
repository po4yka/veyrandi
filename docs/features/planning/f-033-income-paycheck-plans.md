# F-033 — Income plans and split paychecks

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Plan spending around expected earnings while preserving the difference between promised income and money already received.

## Scope

- Record variable income estimates and more than one expected payment per period.
- Split a paycheck across destination accounts, dates, and amounts.
- Compare expected earnings with confirmed income and revise future estimates.
- Show which planned payments contribute to the budget and their confidence or confirmation state.

## Acceptance

- A split payment retains its total and shows each dated allocation without duplicate income.
- An invalid split or missed expected payment is flagged; the app does not create a confirmed receipt from an estimate.

## Dependencies and decisions

Expected income is an obligation/intention, not funding. Support fixed and variable estimates and partial/delayed receipts through exact many-to-many coverage. Destination corrections require reviewed version-checked commands. Unpaid remainder persists until received, revised or explicitly cancelled. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
