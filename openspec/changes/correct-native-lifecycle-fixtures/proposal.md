## Why

Lifecycle fixtures launch before required account setup and require removed unavailable-page identifiers. They cannot review the accepted app or its retained account.

## What Changes

- Complete real first-account setup in isolated stores.
- Inspect actual analysis context and saved account content through resume and process relaunch.
- Retain the original app-switcher image, OCR, privacy-cover and scene-state assertions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `test-validation`: Exercise accepted native content in lifecycle fixtures.

## Impact

Only AppLifecycleTests and ShellPrivacyCoverTests change. Product behavior and image-inspection algorithms do not change.
