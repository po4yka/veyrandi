## Why

The hosted UI2 test counts one More command on Overview, although the accepted Overview composition also offers Customize Overview. The test must enforce the complete current command inventory without removing the privacy checks.

## What Changes

- Require ordered Hide amounts and Customize Overview commands on Overview.
- Keep exactly one Hide amounts command on every other root and preserve dismissal and privacy assertions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: exact native More command inventory for the accepted shell.

## Impact

Only the existing all-root inventory method in UITests/ShellPrivacyTests.swift. No app behavior, dependencies, graph, timeout or privacy policy changes.
