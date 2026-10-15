## Context

Names are user input and can contain financial values. Filtering eligible units cannot define stable account attribution.

## Goals / Non-Goals

Mask only assigned saved account-name labels while preserving explicit targets. Leave financial rules, stores and space headers unchanged.

## Decisions

The public NativeAccountUnitLabel requires a complete validated LedgerBook and ScopedReference<AccountUnit>. It validates scope, unique unit/account identities and exact reference binding. Hidden ordinal is the one-based index in full book.units, including units omitted from a selector. Localizer renders one whole phrase with ordinal and currency placeholders. Consumers convert expected display validation failures to Unavailable; no identity inference is permitted.

## Risks / Trade-offs

The ordinal is stable within the captured accepted book, not an invented persistent account ID. Future removal/reordering must be reviewed at its owner. Public tests use actual accepted Core account commands; native tests create two real accounts and inspect entry selection in hidden mode. Native rendering/VoiceOver remains separate evidence.

## Migration Plan

No schema or format changes; no migration or compatibility code.

## Open Questions

None.
