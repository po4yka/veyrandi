## Why
The installed Estimate snapshot renders the meaning-changing status in secondary gray. DESIGN.md requires label color for that word while the rest of the caption remains secondary.

## What Changes
Make the Estimate text run explicitly use semantic label color within the canonical secondary caption. Preserve the Incomplete hero, localized text, values, layout, and existing snapshot oracles.

## Capabilities
### Modified Capabilities
- `summary-card`: Preserve semantic status emphasis inside a secondary caption.

## Impact
One existing SwiftUI source file and this change. No color token, asset, baseline, model, dependency, or public API change.
