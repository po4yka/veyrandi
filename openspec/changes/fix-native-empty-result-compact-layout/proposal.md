## Why

The complete Russian empty-result message is clipped in compact-height landscape at the largest accessibility text size. The native unavailable label combines a decorative magnifying glass and the title into323 points while the measured clear viewport is260 points. The unchanged strict native fixture correctly rejects it.

## What Changes

- Keep the native ContentUnavailableView and the complete existing localized empty-result text.
- Use Text as its label only when the local vertical size class is compact and Dynamic Type is an accessibility size. Keep the existing magnifying-glass Label in every other size context.
- Preserve native typography, Search and Close behavior, all commands, query/filter semantics, privacy and values. Add no font limit, fixed dimension, locale special case or test exception.
- Qualify the change with the same original two complete phone methods and original geometry, drag, timing, SDK and lifecycle guards.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- app-shell: complete native Transactions empty-result presentation at compact accessibility height. This reuses the active app-shell contracts; their pending canonical synchronization is outside this change.

## Impact

Only TransactionsRoot.swift, this bounded change and a short native handoff addition. Header, ShellIPad, one-neighbor comparison and Title tests remain byte-identical. No model, data, dependency, project graph or reference-image change.
