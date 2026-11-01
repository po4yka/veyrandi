# Proposal

## Why

The original phone Budget contrast journey stopped at native Done readiness before it reached contrast. The final attachment shows a valid enabled, hittable action above the keyboard, but omits the waiter result and evaluation duration. The retained log cannot prove why the wait failed.

## What Changes

- Retain bounded waiter and query timing diagnostics at the existing UI-test helper.
- Reuse geometry already read within the same predicate evaluation.
- Keep the ten-second deadline, every native readiness predicate and the one standard activation unchanged.
- Diagnose the actual failure before selecting any further correction.

## Capabilities

No product or specification requirement changes. This test-only observation/refactor uses `skip_specs: true`. The existing bounded native-state contract remains in force.

## Impact

`UITests/ShellUITestSupport.swift` and the existing Budget public native journey. No application source, dependency, signing, stored data or permission changes. Final current-source and full native checks remain required.
