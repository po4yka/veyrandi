# F-041 — Investment trades and share holdings

Status: Planned. This document defines future scope, not implemented behavior.

## Purpose

Record investment activity with exact quantities and transaction provenance while keeping contributions separate from market changes.

## Scope

- Create named assets and record purchases, sales, quantities, prices, dates, currencies, and fees.
- Show trade history and current recorded share or unit quantities.
- Link cash movements to account records without counting a purchase twice.
- Support manual corrections with a visible reason and preserve source information.

## Acceptance

- A purchase followed by a partial sale produces the expected remaining quantity and linked cash movements.
- An invalid quantity, inconsistent sale, or failed save blocks the trade and leaves previous holdings intact.

## Dependencies and decisions

Needs decimal amounts, asset identifiers, accounts, and currency rules. Decide cost basis, fractional units, corporate actions, income events, and realized-return calculations before implementation.
