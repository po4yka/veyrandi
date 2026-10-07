# Proposal

## Why

Apple CI fails because two card catalogs lost their design-index links and address state.
Security fails on a braces advisory that the owner explicitly accepts until an upstream fix.

## What Changes

- Restore the existing design-index contract in both card catalogs.
- Report and accept only GHSA-vfj7-8cjw-p6xm, including its dependent-package entries.
- Keep every other High/Critical finding and audit retrieval failure blocking CI.
- Keep package versions and the lock unchanged; add no fork or dependency.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: Permit the owner's specific security exception while preserving other audit failures.

## Impact

Two HTML catalogs, a local npm audit policy tool, Security workflow, policy tests,
and dependency-security documentation. No Swift, app dependency, stored data,
signing, or workflow permission changes.
