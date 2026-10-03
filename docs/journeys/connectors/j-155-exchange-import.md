# J-155 — Import exchange trades and transfer evidence

Status: Planned.

## Goal and linked features

Supported financial effects are counted once with source provenance. Features: F-002, F-041, F-042, F-245, F-247.

## Preconditions

The adapter declares supported activity, assets and history limits.

## Main path

1. Select balances, fills, transfers, fees and income datasets.
2. Inspect provider/network asset identity and exact quantity.
3. Group linked trade/fee legs and review cash/owned-account transfer matching.
4. Accept eligible records; inspect unsupported and unvalued portions.

## Result

Supported financial effects are counted once with source provenance.

## Recovery and alternatives

An order is not a trade; missing prices, unsupported margin or uncertain links remain explicit and reviewable.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
