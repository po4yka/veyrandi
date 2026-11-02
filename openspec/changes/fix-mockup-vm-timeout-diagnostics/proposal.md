# Proposal

## Why

Hosted run 39749935490 failed three mockup checks at the shared VM boundary. The log identifies initial script evaluation or the common render call, but does not show elapsed wall time and process CPU use. The cause remains unknown.

## What Changes

- Emit bounded stderr metadata only when the mockup VM reports its existing timeout.
- Identify initialization versus a public page evaluation and measure monotonic wall time and process CPU deltas.
- Preserve the original error, fixed 3000 ms VM deadline, caller stack and failing process status.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: timeout diagnostics at the existing mockup loader boundary.

## Impact

Only `tools/tests/mockup_runtime.cjs`, a focused Python regression module, and this change. No app source, dependency, retry, timeout setting, browser lifecycle or fixture assertion changes.
