## Why

A repeat can show zero instead of a private amount. A large figure can lose digits on screen, and a category can block a change from expense to income without a useful message.

## What Changes

- Keep amounts exact, private and readable. Check the category when the type changes.
- Put common actions first in Add. Make the account, category and date easy to reach.
- Give edits their own actions and keep typed work safe on exit.
- Adapt the input controls to the keyboard and the window.

## Capabilities

### Modified Capabilities

- `ledger-models` defines the native entry and correction contract.

## Impact

The iOS entry sheet, record details, localizations and interaction tests change. The ledger format and calculations stay the same.
