# Proposal

## Why

When the example space cannot open, the error screen offers Retry. A stale or
damaged example fails the same way on every attempt, so Retry never helps and
the only way out is Start with my data. The person loses the example for good.

## What Changes

- On the example error, the action is Reset example instead of Retry. It
  deletes only the example space, then seeds and opens a fresh example.
- The personal error keeps Retry, because its causes can clear, for example
  protected data that is not yet available.
- A debug launch argument damages the example once, so a UI test can reach the
  example error.

## Capabilities

### New Capabilities

### Modified Capabilities
- `service-models`: the first-launch demonstration space gains a reset when it
  cannot open.

## Impact

`App/NativeFirstLaunchView.swift`, `App/NativeAppView.swift`,
`App/NativeStoreConfiguration.swift`, the String Catalog (one new string), and
`UITests/NativeOverviewTests.swift`. No schema, dependency, or privacy change.
