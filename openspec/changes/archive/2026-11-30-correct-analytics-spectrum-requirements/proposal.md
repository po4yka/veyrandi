# Proposal

## Why

Two requirements of the spectrum on the Analytics root do not agree with the code that `main` has. The action requirement gives the records of a category for each group, but the Other group has no records page and opens the Categories report. The states requirement gives the equal neutral groups for each case of hidden amounts, but at an accessibility text size the mark shows no groups, and it does not state the second condition of the ranked list.

## What Changes

- The action requirement states the page of the Other group and of Uncategorized.
- The states requirement states the form of hidden amounts at an accessibility text size and the slope condition of the ranked list.
- No code changes. The requirements take the behavior that the code has.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `app-shell`: the action and the states of the spectrum agree with the built mark.

## Impact

- `openspec/specs/app-shell/spec.md`: two requirements change.
- No source file, test, or stored format changes.
