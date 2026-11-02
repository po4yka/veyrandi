## Why

A person must be able to finish typing a Budget amount without saving or leaving the editor. The native Done action needs a reachable target and must release the actual software keyboard while retaining the unfinished input.

## What Changes

- Specify one localized, form-owned Done input action with a complete native target of at least 44 by 44 points.
- Preserve entered values, the open editor, Save validation and the editing lifetime across a second focus session.
- Use the existing exact parser with a native numbers-and-punctuation keyboard hint for Budget Limit and optional cap input.
- Add normal and largest-text native regressions using real accepted-account setup. Retain the observed public baseline failures and qualify normal, largest, localized, cap, Save/draft and two-rotation input behavior.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `planning-models`: Completing native Budget field input retains the unfinished form and its values.

## Impact

NativeBudgetForm and a focused XCTest UI file. The implementation combines a regular-height Done footer, compact focused native navigation commands, stable viewport-driven row positioning and native numbers-and-punctuation input. No financial calculation, persistence schema, dependency, other form or contrast-floor change. Full Budget detail contrast acceptance stays separate.
