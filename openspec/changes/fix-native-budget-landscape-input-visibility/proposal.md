# Proposal

## Why

The Budget form keeps Limit focused after phone rotation, but the native landscape frame places it behind navigation. The stacked Done and Save footer consumes the available height above the keyboard.

## What Changes

- Require the complete active field inside the actual editor viewport after rotation.
- Preserve raw input, keyboard focus, native Done, Save eligibility and editor lifetime.
- After an observed native assertion red, place Done and Save in the native navigation bar during compact-height focused input; keep the regular footer and center the stable focused row when the actual Form viewport changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: retain visible active Budget input through viewport changes, supplementing `fix-native-budget-input-completion`.

## Impact

Only `NativeBudgetForm.swift`, the stateless `NativeBudgetInputFooter.swift`, `NativeBudgetInputTests.swift` and this contract. No parser, privacy policy, draft, accounting, dependency or project-graph change. The separate Budget contrast finding remains open.
