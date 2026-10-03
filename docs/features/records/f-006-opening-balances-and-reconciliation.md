# F-006 — Opening balances and balance reconciliation

Status: Planned.

## Purpose

Start tracking from a known balance and compare recorded movement with an external statement. Differences must remain visible instead of being hidden through a changed starting value.

## Scope

- Enter an opening amount, currency, and effective date for each account.
- Show the balance derived from the opening value and confirmed records.
- Allow negative opening values where the account model permits them.
- Compare a selected statement balance and date with the ledger result.
- Review a difference and record an explicit adjustment only after user confirmation.

## Acceptance

- An opening balance establishes the account baseline without appearing as ordinary period income.
- Reconciliation displays the expected balance, statement balance, and difference in the same currency.
- Entering an invalid date or rejecting an adjustment leaves the opening value and ledger unchanged.

## Dependencies and decisions

Depends on accounts, exact dates, and manual records. Decide adjustment classification, how earlier entries affect the baseline, and treatment of statements that exclude pending transactions.
