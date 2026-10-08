# Proposal

## Why

The root mockup has response and change-review examples but no processing state.
The owner requested the Libraries.dev orbs in HTML and the existing native orbs
for later iOS implementation.

## What Changes

- Add an explicit offline processing example to Ask AI in the root mockup.
- Use the pinned MIT `thinking-orbs` engine, embedded without network access.
- Add review controls for nine states, 20/64 px, pause, reduced motion, and outcomes.
- Document the native handoff to `VeyrandiUI` and inspect browser output.

## Capabilities

### Modified Capabilities

- `development-workflow`: processing examples in offline screen mockups.

## Impact

Only design artifacts, their documentation, and template tooling change. No Swift,
app dependency, provider, ledger rule, or persistence changes. Difference card and
widget loading placeholders remain static. No commit or publication is included.
