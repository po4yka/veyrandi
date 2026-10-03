# F-245 — Exchange and investment connector datasets

Status: Planned.

## Purpose

Import supported asset activity without confusing orders, trades, transfers, fees or valuation.

## Scope

- Declare balances, holdings/positions, orders, fills/trades, deposits, withdrawals, internal transfers, fees, and income separately.
- Use exact asset quantities and provider/network/contract identity; tickers alone are not unique.
- Group linked base/quote/fee legs; reuse existing trade and cash owners to avoid duplicate financial effects.
- Keep unsupported margin, derivatives, borrowing, rewards or chain events visible; separate prices and confirmation status.

## Acceptance

- One trade and its related cash/fee legs produce traceable effects without recording the cash movement twice.
- An unpriced asset remains unvalued, and unsupported activity cannot silently become zero or an ordinary expense.

## Dependencies and decisions

Uses F-002, F-007, F-041–F-043, F-244, F-247. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
