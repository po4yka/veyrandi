# Proposal

## Why

The meaningful authentication explanation and Hide amounts footer in native Settings use the system secondary style. Actual app-switcher captures place their core glyphs below the regular-text floor. These reduced captures identify the leaves but do not replace a full native pixel test.

## What Changes

- Test each complete native caption against the existing 4.5:1 normal-text floor in light appearance.
- Apply the existing ShellSecondaryLabel asset only to these two leaves after the native red is observed.
- Preserve copy, layout, privacy actions, authentication authority and the six existing privacy tests.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `color-system`: enforce the existing text floor for the two native Settings privacy captions.

## Impact

Only SettingsSheet.swift, ShellPrivacyTests.swift and this change are in scope. No asset, dependency, permission, persistence, global style or measurement algorithm changes are needed.
