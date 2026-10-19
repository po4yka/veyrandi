# Proposal

## Why

Manual entry on iPad can leave a numeric popover above the keyboard with a full-window dismiss region. Done remains visible but cannot be activated, so input cannot be completed normally.

## What Changes

- Keep native numeric entry and one working Done action on iPhone and iPad.
- Preserve exact raw input, locale parsing, privacy and explicit save/discard behavior.

## Capabilities

### Modified Capabilities

- `service-models`: require usable completion of native manual numeric input.

## Impact

NativeEntryForm keyboard hints and installed-app entry tests. Reuse the current Budget numeric keyboard pattern. No financial calculation, stored format, dependency or permission changes.
