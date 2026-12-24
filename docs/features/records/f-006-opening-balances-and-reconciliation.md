# F-006 — Opening balances and balance reconciliation

Status: In the app.

## Purpose

Start tracking from a known balance and compare recorded movement with an external statement. Differences must remain visible instead of being hidden through a changed starting value.

## Scope

- Enter an opening amount, currency, and effective date for each currency unit in an account.
- Show the balance derived from the opening value and confirmed records.
- Allow zero and negative openings for every account unit.
- Edit opening amount or day after later activity with an explicit balance preview.
- Retain earlier history without adding pre-anchor events again to later balances.
- Compare a selected statement balance and date with the ledger result.
- Review a difference and record an explicit adjustment only after user confirmation.

## Acceptance

- An opening balance establishes the account baseline without appearing as ordinary period income.
- Reconciliation displays the expected balance, statement balance, and difference in the same currency.
- Entering an invalid date or rejecting an adjustment leaves the opening value and ledger unchanged.

## Dependencies and decisions

Depends on one editable day-start opening per account unit. Zero and negative openings are allowed. Pre-anchor entries stay in history but do not contribute again to later balances. Reconciliation adjustment is distinct from opening edit and period income. Compare only the named statement/date/status basis; pending evidence is not accepted movement. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
