## Why

A stored financial day changes in the Mac journal and proposal review if the device zone skipped that day. The Mac pull request check also omits the Release executable, and the window test runner accepts incomplete results.

## What Changes

- Format stored financial dates independently of local clock transitions.
- Check store selection in the built Debug and Release apps.
- Require passing results from the desktop test runs and distinct grant handoffs.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell` — Preserve financial dates in the Mac ledger.
- `development-workflow` — Verify Mac products and desktop test results.

## Impact

The native Mac views, Mac logic tests, local desktop runner, and Apple CI are affected.
