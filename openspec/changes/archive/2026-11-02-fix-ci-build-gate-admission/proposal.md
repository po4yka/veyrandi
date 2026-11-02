# Proposal

## Why

Apple CI run 39010006117 rejects source checks and finalization at machine-gate admission, before their commands run. The coordinator requires a numeric slot in addition to the documented held marker, although slot identifiers are not part of the shared gate contract.

## What Changes

- Require the documented `BUILD_GATE_HELD=1` admission marker without inspecting slot metadata.
- Keep every heavy workflow command behind the installed machine gate.
- Cover admitted execution, child exit status and rejection before child launch at the public CLI boundary.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: accept the shared machine-gate admission contract.

## Impact

Changes are limited to the CI coordinator, its tooling tests and CI documentation. No dependency, host installation, application, data or concurrency limit changes. Acceptance requires public CLI regressions, the repository check and observation of the pushed Apple CI run.
