# Proposal

## Why

The reviews of `ehmo/platform-design-skills` and `ceorkm/mobile-app-ui-design`
found one gap that applies to Veyrandi. `ios-accessibility` checks touch targets
but states no size, and the mockup taste review has no target check. Apple's
Human Interface Guidelines state a default hit region of 44 × 44 pt and an
absolute minimum of 28 × 28 pt on iOS and iPadOS.

## What Changes

- Add the 44 × 44 pt hit region, the 28 × 28 pt minimum with a stated reason,
  and spacing between controls to the layout row of `ios-accessibility`.
- Add check A10 Small target to the `ios-html-mockup` taste review. It links to
  `ios-accessibility` for the rule.
- Refresh the two lock entries.

## Capabilities

No app or canonical specification behavior changes. Use `skip_specs: true`.

## Impact

Two local skills and the skill lock. No app code, mockup, or test changes. The
review rule applies to new and changed screens and artifacts; existing screens
and mockups were not audited in this change.
