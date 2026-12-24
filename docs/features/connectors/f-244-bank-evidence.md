# F-244 — Normalized bank and payment-service evidence

Status: Rules only.

## Purpose

Represent source money, balance basis, dates and status precisely before ledger review.

## Scope

- Normalize exact decimal amount/currency/sign, source IDs/revisions, booking/value timestamps, and date-only precision.
- Keep available/current/ledger/credit balances separate with timestamp and source coverage.
- Preserve unknown pending/settlement/correction semantics and parsing warnings; no invented fields or silent zero.
- Keep source evidence separate from user categories, labels, and corrections.

## Acceptance

- Invalid precision or malformed required data becomes an explicit failed/partial import item.
- A delayed or available-balance result cannot be shown as a complete fresh ledger balance.

## Dependencies and decisions

Uses F-006–F-007, F-024, F-092, F-246–F-247. Read [connector architecture](../../connectors/architecture.md) and [source contracts](../../connectors/source-contracts.md). Select source-specific eligibility and tests before implementation.
