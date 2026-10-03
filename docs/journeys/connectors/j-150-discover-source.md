# J-150 — Discover an eligible financial source

Status: Planned.

## Goal and linked features

Only a declared eligible source can proceed to authorization. Features: F-090, F-240, F-252.

## Preconditions

The bundled registry has declared supported and unavailable routes.

## Main path

1. Filter sources by country, account type and required data.
2. Inspect history depth, recipients, fees and authentication prerequisites.
3. Choose an eligible route or a manual/file alternative.

## Result

Only a declared eligible source can proceed to authorization.

## Recovery and alternatives

Unknown coverage or missing required service remains explained and unavailable; do not guess provider support. A source requiring an operator backend cannot start authorization. Offer supported direct/provider-hosted routes or manual/file import under [product decisions](../../product-decisions.md).

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
