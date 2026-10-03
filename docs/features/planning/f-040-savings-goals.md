# F-040 — Savings goals and contributions

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Track progress toward a named savings goal without confusing money moved between accounts with an expense or a gain.

## Scope

- Create a target amount, currency, optional date, image, and optional linked savings account; pooled funding is supported.
- Record contributions, recurring contributions, and withdrawals with transaction links.
- Show the starting balance, progress, remaining amount, and contribution history.
- Show dated contribution suggestions and completed-goal history; estimates do not allocate cash.
- Choose budget treatment and whether the linked holdings already appear in net worth.
- Linked purchase or expense plans reuse one funding allocation through F-204; the same goal balance cannot fund each plan in full. See [planned spending](../../planned-spending/calculation-rules.md).

## Acceptance

- A contribution and withdrawal update goal progress while keeping transfers separate from expense totals.
- An unsupported conversion or failed transfer leaves the goal unchanged and explains why progress could not update.

## Dependencies and decisions

Goals share FundingTarget/FundingAllocation with budgets and plans. Pooled backing is default; optional account-unit backing is explicit. Multiple goals cannot claim the same funds. Overfunding is visible and does not increase assets. Contribution reversal updates linked funding atomically; forecasts never assign money. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
