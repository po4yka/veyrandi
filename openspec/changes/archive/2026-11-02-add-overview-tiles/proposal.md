# Proposal

## Why

The owner asked for compact tiles on the Overview, after Cash flow, two in a row, and each tile answers its own question (DESIGN.md section 4, owner request of 2026-10-11). The root screen mockup already shows them. The dashboard block identity contract lists only twelve kinds, so a layout cannot hold a tile as a block, and Customize cannot add, hide, or move it. The contract must name the tile kinds and the new default arrangement before native work starts.

## What Changes

- Add five dashboard block kinds: week spending, top spending, net worth change, liabilities, and assets. The goal tile reuses the existing goals kind, and the existing debt kind stays the Debt block.
- Change the default arrangement to: cash flow, week spending, top spending, net worth change, liabilities, assets, goals, accounts, upcoming payments, categories, context, insights.
- Keep the rule of at most one block per kind, and keep a duplicate tile kind an error.
- Update feature F-079 with the tile kinds and the new default arrangement.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: the requirement "Dashboard block identity" lists the new kinds and states the default arrangement.

## Impact

Contract and documentation change. The root screen mockup already implements the tiles as a reference. No Swift type, test, or screen changes here; the `DashboardBlockKind` enum and the tile screens follow in a later slice that starts from these scenarios with TDD. Production TDD is not applicable to this change, because it changes only the contract. The pre-release policy applies: no stored layout is migrated, and a new layout starts from the new default.
