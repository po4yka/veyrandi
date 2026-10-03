# F-202 — Planned events and multi-stage expenses

Status: Planned.

## Purpose

Prepare future costs such as relocation or travel with multiple amounts, dates, and payment stages.

## Scope

- Create a future expense or event with category, date/window, notes, and optional link to a trip or shared book.
- Add components and milestones: transport, tickets, service fees, deposits, and later balances. Keep payment deadlines separate from the event date.
- Mark optional components, refundable deposits, and assumptions. Reuse linked planned records, installments, and bills instead of duplicating them.
- Track booking or commitment separately from paid and fulfilled states. A plan can remain open after an advance payment.

## Acceptance

- A relocation deposit appears in required cash while its refundable classification remains separate from consumed spending.
- Linked trip or installment costs appear once in forecasts; a missed deadline creates no payment or booking.

## Dependencies and decisions

Payment stages link obligations independently from fulfillment milestones. Deposits create cash exposure; return reduces exposure, retention creates consumed cost, dispute remains uncertain. Use actual evidence and retained accepted rates. No booking or provider payment is initiated. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
