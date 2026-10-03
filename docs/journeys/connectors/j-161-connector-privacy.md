# J-161 — Inspect connector data rights and privacy

Status: Planned.

## Goal and linked features

Finance access has explicit bounded recipients and controls. Features: F-076, F-240, F-242, F-250.

## Preconditions

The source has declared data, rights, storage and recipients.

## Main path

1. Inspect direct/intermediary recipients and requested datasets.
2. Select account/range scope and retention choices.
3. Connect without implicit AI, cloud or Shortcuts sharing.
4. Review current rights and revoke or disconnect when needed.

## Result

Finance access has explicit bounded recipients and controls.

## Recovery and alternatives

Changed recipients/scopes need renewed review; diagnostic and export paths exclude credentials and private raw payloads.

## Decisions

Choose the exact adapter, supported fields, account/range scope, and source-specific acceptance evidence. See [implementation tasks](../../connectors/implementation-plan.md).
