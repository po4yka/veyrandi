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

## Dependencies and decisions

Depends on calculation and reporting contracts, F-065, F-069, and F-082. Choose the default daily question and allowed block set before implementation. Customization changes presentation only; it must not silently alter ledger rules or the inclusion of financial records.
