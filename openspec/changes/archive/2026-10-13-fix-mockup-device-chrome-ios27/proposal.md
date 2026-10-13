# Proposal

## Why

The 2026-10-13 device audit compared the iPhone 18 Pro Max frame and its system
chrome in the HTML mockups with Apple specifications and the iOS 27.0 Simulator.
The device body and screen are correct. Six chrome defects remain:

1. The Live Activity boards draw a 126 pt sensor gap, but the device frame draws
   a 94.67 pt Dynamic Island. Apple publishes no island size.
2. The device frames have no Camera Control, which the iPhone 18 Pro Max has.
3. The status bar icons are smaller and farther right than in iOS 27.
4. The scroll edge uses the iOS 26 soft fade. iOS 27 uses a hard edge with a hairline.
5. The glass rim is weaker and the glass shadow is larger than in iOS 27. In dark
   appearance, the selected tab is lighter than the bar; iOS 27 makes it darker.
6. The menu and the medium sheet do not use the measured native geometry, and the
   sheet backdrop is darker than native.

## What Changes

- Use the device-frame island in every Live Activity board and mark its size as an estimate.
- Draw the flush Camera Control on each iPhone frame.
- Use the measured iOS 27 status bar positions and glyph sizes.
- Use a hard scroll edge band with a hairline.
- Use the measured glass rim, shadow, and dark tab selection.
- Use the measured menu and medium sheet geometry and the native backdrop dimming.
- Record the measured values and their sources in the visual system reference and the handoffs.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: add a requirement that mockup device chrome follows
  one measured profile.

## Impact

Only the HTML mockups, their handoffs, the visual system reference, its skill lock
entry, and regression tests change. Native app code, financial rules, DESIGN.md
decisions, and dependencies do not change. There is no migration or compatibility work.
