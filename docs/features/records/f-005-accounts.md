# F-005 — Accounts and account types

Status: Planned.

## Purpose

Organize records by account. Provide defaults and totals without presenting manual balances as a bank connection.

## Scope

- Create, rename, reorder, and archive accounts with a name, type, and currency.
- Support cash, bank, savings, deposit, credit, and investment account classifications where their domain rules apply.
- Choose a default account for entry and open an account-specific record list.
- Show negative balances rather than replacing them with zero.
- Choose whether an account contributes to consolidated asset totals.
- Divide eligible account funds into named allocations without duplicating balances.

## Acceptance

- Saving in the default account shows that account before confirmation and updates its own record list.
- Archiving prevents new default use while preserving past records and their account identity.
- An account with existing records cannot change type or currency through a silent reinterpretation of those records.

## Dependencies and decisions

Depends on ledger and financial account rules. Decide type behavior, currency edits, allocation semantics, and defaults. No live bank balance is implied.
