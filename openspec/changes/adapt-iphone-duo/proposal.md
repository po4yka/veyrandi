# Proposal

## Why

iPhone Duo changes the available width and bar axis without changing the user's task.
The shell currently opts into adaptive navigation on iPad only. Its custom Add
label also prevents the system from selecting a vertical representation.

## What Changes

- Use native sidebar navigation at regular width on iOS 27 and native tabs at compact width, with one stable shell.
- Give native toolbar actions semantic titles and images so system bars can adapt.
- Verify search cancellation, active entry, independent navigation, and privacy through layout changes.
- Preserve the iOS 26 deployment floor and the current single-scene model.
- Build and validate native Duo presentation with pinned Xcode 27.1 or later and a separate reviewed screenshot profile for that SDK.
- Add Duo-specific acceptance with Xcode 27.1 or later when that toolchain is available. Record unavailable checks explicitly.
- Allow native validation artifacts on a selected output volume, with isolated run logs, so the full Duo regression gate can complete without filling the system disk.
- Expose first-account currency and input controls within the actual native viewport before test-driver taps when outer-display bars or the keyboard obscure them.

## Capabilities

### New Capabilities

- `app-shell`: extend the shell capability already defined by the active navigation-shell change; it is not yet in the canonical spec inventory. Add independent adaptive requirements without replacing its financial workflows.

### Modified Capabilities

- `test-validation`: add exact SDK 27.1 validation and image-comparison acceptance for the native Duo build.

## Impact

Native shell and toolbar views, installed-app navigation tests, design guidance,
and acceptance evidence. No financial calculations, stored formats, production
dependencies, signing, accounts, or multiwindow capability changes.
