## Why

Host Difference card tests currently throw Vision e5rt error 13 before checking rendered text. A modern Swift Vision request completed the same retained actual card and line crops without a deprecated CPU-only flag.

## What Changes

- Use the current async text-recognition API for host card checks, with explicit supported CPU selection.
- Preserve revision 3, accurate recognition, fixture language, language correction, full-resolution crops, and all existing financial and privacy assertions.
- Fail unsupported compute selection and recognition errors without fallback or retry.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: deterministic host card recognition and explicit recognition failures.

## Impact

Only the host card render helper and its two test methods change. No app behavior, dependency, deployment minimum, Simulator checker, or snapshot baseline changes.
