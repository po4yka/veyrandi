# F-130 — Provider payment, transfer, and exchange handoff

Status: Planned.

## Purpose

Plan a user-confirmed route to an eligible provider for an actual payment, transfer, or currency exchange. A ledger entry cannot move money.

## Scope

- Show eligible action types, account, recipient, amount, currency, quoted rate, fees, and quote expiry before opening the provider.
- Require a separate provider authorization and explicit confirmation for each action. Read-only access and an AI suggestion grant no payment authority.
- Track draft, handed-off, pending, confirmed, failed, and unknown results with provider references. Match confirmed activity to the ledger.

## Acceptance

- Returning from the provider without a confirmed result leaves the action pending or unknown and creates no paid record.
- A confirmed currency transfer preserves both amounts and fees; a later feed match does not create another transfer.

## Dependencies and decisions

Depends on F-002, F-007, F-022, and F-090–F-092. This is conditional future scope. Decide provider eligibility, action permissions, confirmation evidence, recipient validation, and reconciliation before implementation. A quote is not an executed trade.
