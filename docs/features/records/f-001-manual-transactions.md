# F-001 — Manual expense and income entry

Status: In the app.

## Purpose

Record money spent or received with enough detail to check balances and reports. A short entry path must retain a clear transaction type, account, amount, currency, and date.

## Scope

- Enter expense or income with decimal amounts, a currency code, and locale-aware number input.
- Show amount first, with a money keypad and a visible save action.
- Add an optional category, note, payee, tags, and report-exclusion setting.
- Record the entry source and keep user values separate from derived totals.
- Support local entry when network services are unavailable.
- Reject zero movements and checked numeric overflow without a product amount ceiling.
- Record refunds as separate actuals, linked to the purchase when known.

## Acceptance

- Saving a valid expense or income updates the selected account and relevant totals exactly once.
- Invalid numbers or missing required fields show a field error and leave balances unchanged.
- After a storage failure, the entered values remain available and no success state is shown.

## Dependencies and decisions

Depends on accounts, exact fiat values and local storage. Type, account unit, nonzero amount and financial date are required; category is optional. Entry uses magnitude plus purpose; movements are signed. Conversion uses half-even rounding. Refunds are separate actuals with own-period default attribution. See [domain rules](../../domain-model.md) and [logical data](../../data-model.md).
