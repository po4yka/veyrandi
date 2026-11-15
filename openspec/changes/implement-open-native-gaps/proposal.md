# Proposal

## Why

`complete-native-ui-inventory` finished its tasks, and the owner dropped its final check
on 2026-11-13. Its gap audit still lists 64 open native gaps. The owner decision of
2026-11-11 (`docs/product-decisions.md`, "Mockup gaps in the first release") puts the
open rows into the first release, with the exceptions that the decision names. The
inventory change is archived, so the gaps need an active home. The HTML mockups that
described them are retired; [open-gap-requirements.md](open-gap-requirements.md) states
each one without them.

## What Changes

- Keep the requirements of the 64 open gaps in this change as the first-release backlog,
  keyed by section and row (`OV`, `CA`, `AN`, `SE`, `SY`).
- Before work on a row, check the current code: the state of each row is the audit state
  of 2026-11-10, and later work can have closed it.
- Implement each row in its own bounded change with its spec deltas and tests, or record
  an owner deferral here. This change holds no spec deltas itself.

## Capabilities

### New Capabilities

None. The implementing changes add or modify the requirements.

### Modified Capabilities

None. This change is a tracked backlog (`skip_specs: true`).

## Impact

- No code or spec change in this change.
- Links in `docs/design/README.md`, `docs/design/spec/15-remaining-implementation-decisions.md`,
  and `docs/design/decision-log.md` point here.
