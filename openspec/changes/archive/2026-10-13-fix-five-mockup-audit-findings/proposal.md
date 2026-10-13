# Proposal

## Why

The current mockup audit found missing widget scope at larger text, a truncated
Russian title, review copy inside Ask AI, stale decision labels, and an undefined
review-panel value. These defects obscure the intended design and its acceptance.

## What Changes

- Keep the configured space visible on medium widgets at L and xxL.
- Wrap the small Russian Cash flow title without losing its period or space.
- Keep prototype notices and route-off fixture examples in the review layer.
- Correct accepted hero-size and space-avatar decision labels.
- Render the Records review panel without an undefined value.
- Update both affected handoffs and inspect EN/RU at L and xxL.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: clarify the existing HTML routing requirement for
  visible scope, review-layer separation, and current design decisions.

## Impact

Only root and widget HTML mockups, their handoffs, regression tests, and OpenSpec
evidence change. Native app code, financial rules, dependencies, and other design
proposals remain outside this change. There is no migration or compatibility work.
