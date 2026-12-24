# F-079 — Dashboard blocks and primary figures

Status: In the app.

## Purpose

Give the user a clear daily question and control over supporting information.

## Scope

- Label each figure with its period, space, currency, and calculation meaning.
- Plan a primary spending, available-money, or upcoming-event view.
- Allow supporting blocks to be hidden, reordered, or restored to a default.
- Keep account cash, allocations, valuations, and expected charges distinct.
- Support totals, trends, recent records, account cards, and focused task links.
- Offer six compact kinds that follow Cash flow (Week and Top spending as chart tiles; Net worth, Liabilities, Assets, and the goal as rows of one card, owner decision of 2026-12-21 in section 4 of the design); the initial arrangement lists Cash flow, Week, the four rows, Accounts, and Upcoming payments. The tiles of 2026-10-11 were two in a row: week spending (this week's expense against the same weekdays of last week), top spending (this week's spending by category), net worth change (the change by month, with this month split into recorded cash flow and valuation change), liabilities (what is owed and its trend since the first snapshot), assets (the asset mix as shares that add up to 100%), and the goal (the first goal's progress; a reached goal says so). Each tile is its own block kind (`weekSpending`, `topSpending`, `netWorthChange`, `liabilities`, `assets`, and the existing `goals`), and a layout holds at most one block per kind.

## Acceptance

- Reordering a block preserves its data and displays the same period and container after relaunch.
- An empty or incomplete calculation explains missing inputs instead of presenting an unexplained zero or a misleading available balance.

## Dependencies, defaults and gates

Follow DESIGN.md: cash flow, week spending, top spending, net worth change, liabilities, assets, goals, accounts, upcoming payments, categories, active context and insights by default. At larger text sizes the tiles use one column. Layout belongs to each person/space. Missing data remains empty/partial. Customization does not change authoritative financial inclusion or rules.

Use the [product baseline](../../product-decisions.md),
[domain model](../../domain-model.md), and
[security and recovery](../../architecture/security-and-recovery.md) as applicable.
