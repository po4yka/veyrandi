# Proposal

## Why

On 2026-10-06 the owner limited Geist to hero figures and summary sentences
(DESIGN.md §2). Other content uses the system font. `VeyrandiTypography` still maps
every content style to Geist, so new screens would use the wrong typeface.

## What Changes

- Map the content styles (title, headline, body, callout, caption) to system text
  styles with Dynamic Type.
- Add display styles for a hero figure (Geist Bold), a summary sentence (Geist
  SemiBold), and summary chip text (Geist Medium), each relative to a native text
  style.
- Expose the selected face of each style for tests.
- Keep the four bundled Geist faces, the license, and the registration.
- Record and review the home screenshot references of both supported profiles,
  because the home title and description change to the system font.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `typography`: Geist is the display typeface; other product content uses the
  system font.

## Impact

`Sources/VeyrandiUI/VeyrandiTypography.swift`, the typography unit tests, and the
home screenshot references of the `xcode27-ios26.5` and `xcode27-ios27` profiles.
No dependency, resource, data, permission, or platform change.
