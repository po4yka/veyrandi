# Proposal

## Why

The HTML mockups draw Liquid Glass as a blur with a rim and a shadow. Reviewers
cannot see how the chrome reads with the iOS 27 glass setting (clear or tinted),
with Reduce Transparency, or with Increase Contrast. The mockups also do not show
the lensing at glass edges, a moving highlight, shape morphing, or press feedback.
No repository tool produces native glass screenshots to compare with.

## What Changes

- Add the shared review key `glass` (`regular`, `clear`, `tinted`, `reduced`,
  `contrast`). The root screens, the calendar, and the two card catalogs read it;
  the index sets it for all embeds.
- Add press feedback to glass controls, with a Reduce Motion equivalent.
- Add the root review key `glassfx=on`: lensing at the edges of the tab bar and the
  toolbar glass (Chromium only; other browsers keep the blur), a rim highlight that
  follows the pointer, and a button menu that morphs from its button.
- Add `tools/native-chrome-probe.sh`: it builds a small SwiftUI probe in a
  throwaway Simulator and saves native glass screenshots in light, dark, and
  Increase Contrast to `.local-output/`.
- Record the measured and estimated values in the visual system reference.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add a requirement for glass review states, glass
  fidelity effects, and the native glass reference.

## Impact

HTML mockups, the design index, the review-state documentation, the visual system
reference and its lock entry, a new probe tool, and template tests change. Native
app code, financial rules, and dependencies do not change. There is no migration
or compatibility work.
