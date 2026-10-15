# Proposal

## Why

The documented real-model capability lane is opt-in. Its runtime-disabled test still registers in normal runs, which emits one skipped case and fails the unchanged zero-skip native result policy.

## What Changes

- Register the real-model test only with an explicit compiler condition; compile its complete method in normal builds.
- Preserve actual generation, durable history, unchanged ledger and replay assertions when explicitly selected. An unavailable model remains a failure.
- Update the one current qualification command. Normal checks gain no model-generation credit and no skip exception.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: distinguish optional real-model qualification registration from mandatory normal tests.

## Impact

One existing Swift test registration, the current testing command and validation contract. No app behavior, target, dependency, model provisioning or host setting changes.
