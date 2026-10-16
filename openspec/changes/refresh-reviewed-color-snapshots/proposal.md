## Why

The normal Xcode 27 snapshot comparison executes all 34 methods and reports 17 image differences after committed semantic-caption and Slate tint changes. The baseline images must reflect reviewed intended changes. Review also found a real Estimate emphasis regression; correct that source before recording.

## What Changes

- Record explicit review candidates for each affected supported runtime profile.
- Preserve primary Estimate and Incomplete words, exact values and existing layouts.
- Accept only images whose changes are explained by the reviewed source and design.
- Run all 34 comparisons in normal recording-disabled mode on each affected profile.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: reviewed reference images for existing color contracts.

## Impact

Existing snapshot profile PNGs and this evidence. No thresholds, assertion inventory, runtime profile, fixture data or application execution authority changes. The separate status-emphasis source fix is a dependency.
