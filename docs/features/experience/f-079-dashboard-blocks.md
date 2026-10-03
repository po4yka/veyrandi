# F-079 — Dashboard blocks and primary figures

Status: Planned.

## Purpose

Give the user a clear daily question and control over supporting information.

## Scope

- Label each figure with its period, space, currency, and calculation meaning.
- Plan a primary spending, available-money, or upcoming-event view.
- Allow supporting blocks to be hidden, reordered, or restored to a default.
- Keep account cash, allocations, valuations, and expected charges distinct.
- Support totals, trends, recent records, account cards, and focused task links.

## Acceptance

- Reordering a block preserves its data and displays the same period and container after relaunch.
- An empty or incomplete calculation explains missing inputs instead of presenting an unexplained zero or a misleading available balance.

## Dependencies, defaults and gates

Follow DESIGN.md: cash flow, accounts, upcoming payments, categories, active context and insights by default. Layout belongs to each person/space. Missing data remains empty/partial. Customization does not change authoritative financial inclusion or rules.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
