## Why

The installed shell reports a SwiftUI state-update warning after real first-account setup and during submitted Search. The application must preserve native navigation without an undefined update cycle.

## What Changes

- Compare the native container's automatic placement with its forced sidebar default.
- Keep one sidebar-adaptable TabView, the five destinations, their independent stacks and native sidebar controls.
- Require the actual SDK runtime-warning inventory and retained native interactions before integration.

## Capabilities

### New Capabilities

- `adaptive-shell-runtime`: Native adaptive navigation without state-update warnings.

### Modified Capabilities

None.

## Impact

One AppShell placement modifier. The comparison does not authorize a custom sidebar, a replacement container, warning suppression, deferred binding writes or changed Search assertions.
