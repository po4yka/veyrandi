## Why

Quick entry gives the amount the same weight as other rows. On iPad the label and insertion point can be far apart. After a type change the form shows a rejected category as the current choice and separates it from the explanation.

## What Changes

- Show the amount, its unit and the party as a clear starting point in quick entry.
- Keep the save destination and type clear. Group the category problem with the actions to resolve it.
- Apply a replacement category and the tags on the amount to the new income or expense when the person changes a repeated record.

## Capabilities

### Modified Capabilities

- `ledger-models` covers native quick entry and review before save.

## Impact

The iOS transaction form, English and Russian strings, entry preparation and related tests change. Money calculations and stored records stay the same.
