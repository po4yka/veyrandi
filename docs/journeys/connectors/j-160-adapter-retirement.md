# J-160 — Handle a disabled or changed source adapter

Status: Planned.

## Goal and linked features

A broken source stops without deleting accepted finance records or hiding the gap. Features: F-089, F-248, F-249, F-252.

## Preconditions

A bundled connector is no longer eligible or its source contract is invalid.

## Main path

1. Stop affected new requests and reject late ingestion.
2. Inspect status, last successful coverage and retained history.
3. Choose disconnect, manual/file recovery, or a reviewed updated app build.

## Result

A broken source stops without deleting accepted finance records or hiding the gap.

## Recovery and alternatives

A remote configuration or malformed response cannot install executable replacement code or silently expand consent.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
