# F-040 — Savings goals and contributions

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Track progress toward a named savings goal without confusing money moved between accounts with an expense or a gain.

## Scope

- Create a target amount, currency, optional date, image, and linked savings account.
- Record contributions, recurring contributions, and withdrawals with transaction links.
- Show the starting balance, progress, remaining amount, and contribution history.
- Show dated contribution suggestions and completed-goal history; estimates do not allocate cash.
- Choose budget treatment and whether the linked holdings already appear in net worth.
- Linked purchase or expense plans reuse one funding allocation through F-204; the same goal balance cannot fund each plan in full. See [planned spending](../../planned-spending/calculation-rules.md).

## Acceptance

- A contribution and withdrawal update goal progress while keeping transfers separate from expense totals.
- An unsupported conversion or failed transfer leaves the goal unchanged and explains why progress could not update.

## Dependencies and decisions

Needs accounts, transfers, recurring rules, and net worth. Decide target-date forecasts, multiple-goal allocations, overfunding, contribution reversals, and protection against duplicate asset totals.
