# F-005 — Accounts and account types

Status: In the app.

## Purpose

Organize records by account. Provide defaults and totals without presenting manual balances as a bank connection.

## Scope

- Create, rename, reorder, and archive accounts with a name, type, and one or more independent currency units.
- Support cash, bank, savings, deposit, credit, and investment account classifications where their domain rules apply.
- Choose a default account for entry and open an account-specific record list.
- Allow negative balances and show the signed amount, deficit and funding shortage.
- Choose whether an account contributes to consolidated asset totals. The setting returns with the consolidated-total derivation; no stored setting exists without a reader.
- Divide eligible account funds into named allocations without duplicating balances.

## Acceptance

- Saving in the default account shows that account before confirmation and updates its own record list.
- Archiving prevents new default use while preserving past records and their account identity.
- An account with existing records cannot change type or a currency unit through a silent reinterpretation of those records.

## Dependencies and decisions

Depends on Account and AccountUnit. One account contains independent currency units. Bank, cash, savings and deposit are initial types; later credit/investment types retain their own financial rules. Currency changes add or archive a unit instead of relabeling history. Negative balances are allowed with deficit handling. No live balance is implied. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
