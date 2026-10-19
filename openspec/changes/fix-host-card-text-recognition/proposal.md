## Why

The modern host OCR migration passed only with image export enabled. The normal repository check and controlled no-export narrow test still fail in Vision. Three bounded follow-up candidates also failed. The migration is withdrawn rather than presented as a fix.

## What Changes

- Restore the two host card test files to their original implementation from `13983a9547d6d655debaff07a40837dfa6ce5dc0`.
- Preserve every original financial, privacy, geometry, narrow-layout, and OCR error assertion.
- Retain the observed red results and conditional export-enabled greens. The normal host Vision failure remains unresolved; no external or framework root cause is proved.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: retain actual rendered evidence and explicit recognition failures without requiring the rejected API migration.

## Impact

Only the two host card test files and this change's planning artifacts are affected. No app behavior, dependency, deployment minimum, Simulator checker, baseline, or quality gate changes. This withdrawal does not complete the underlying host OCR fix.
