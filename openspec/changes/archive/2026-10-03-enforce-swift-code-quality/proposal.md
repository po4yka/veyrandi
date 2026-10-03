# Proposal

## Why

Swift lint and format checks exist, but their size budgets are mostly implicit.
Semantic analysis is absent. Make quality limits explicit before finance modules grow.

## What Changes

- Set production and test size budgets in SwiftLint, with strict local and CI checks.
- Keep the bundled formatter; add explicit safe formatting rules and one lint command.
- Add a clean unsigned build and SwiftLint semantic analysis lane with coverage checks.
- Fail on compiler warnings, missing compiler coverage, invalid inputs, and violations.
- Document measured rule scope, exceptions, tool versions, and validation evidence.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: Add a reproducible Swift code quality gate.

## Impact

Development scripts, SwiftLint/format configuration, CI and agent guidance change.
No production library, account, license purchase, data model or app behavior changes.
Existing concurrent project identity and test-environment edits remain intact.
