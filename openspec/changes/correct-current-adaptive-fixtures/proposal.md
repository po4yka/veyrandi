# Proposal

## Why

Four adaptive fixtures still launch the pre-setup shell and require unavailable placeholder text. They cannot review current native destinations, the Manual chooser, or account analysis across rotation.

## What Changes

- Establish each fixture through fresh native account setup.
- Assert current accepted root content, real Search results, the native Manual chooser and account-analysis context.
- Preserve all native toolbar, keyboard, selected destination, largest Russian text and canonical Portrait checks.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: adaptive installed-app fixtures exercise accepted native content and preserve their complete rotation and interaction assertions.

## Impact

Only UITests/ShellIPadTests.swift, UITests/ShellOrientationTests.swift and this change are in scope. No production behavior, dependency, shared helper, generated graph or baseline changes apply. Qualification runs the complete existing ten-case iPad lane once on a dedicated iPad, including the four changed methods.
