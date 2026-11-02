## Why

Legacy toolbar fixtures expect empty shell components after launch. The real accepted application has an actual first account and current native destinations. Search also needs its actual command before the field and keyboard exist. These obsolete fixture assumptions prevent review of the implemented routes.

## What Changes

- Use the existing real first-account helper with a fresh case store for all five toolbar and three Search cases.
- Assert current native destination identities and exact synthetic account/zero-amount facts in English and Russian.
- Exercise explicit Search activation, native localized Close, submitted-query retention and the separate Clear command.
- Preserve toolbar labels, the five destinations, normal/largest control reachability and native transaction-row assertions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: accepted toolbar and native Search fixture contracts.

## Impact

Only UITests/ShellToolbarTests.swift and UITests/ShellSearchTests.swift plus this change. The existing accepted setup helper is already committed. No production view, amount formatter, palette, target graph, screenshot baseline or native execution authority changes. Known Menu interaction and System appearance failures remain separate.
