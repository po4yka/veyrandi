# Proposal

## Why

The research record of the light optics lists five open parts of the tilt and touch responses. A comparison with the code (2026-12-01) shows that three of them are done or done by composition, and two are real: Settings has no switch for the responses, and the tilt uses the axes of the device, so a tilt to a side moves the light up and down when the interface is in a landscape orientation. The owner decided each open part on 2026-12-01.

## What Changes

- Settings gets one switch, "Tilt and touch effects", in the Appearance group below the Haptics switch, on by default. While it is off, the tilt response, the touch response, and the read of the device motion sensor stop. The light continues to move. This replaces the owner decision of 2026-11-28 for a "Tilt effects" switch that stopped only the tilt.
- The tilt follows the orientation of the interface: a tilt to the right side of the screen has the same result in each orientation of an iPhone and of an iPad window in a compact width.
- The highlight band of a tilt on the hero threads of the Overview root becomes a part of the contract. The code draws it since the tilt response reached the Overview root (2026-11-29), because the hero reads the responses of its page; the records said that it was not built. No drawing code changes.
- A DEBUG launch argument holds a fixed tilt on the Overview root, so that the Simulator, which has no motion sensor, can show the band of a card and of the hero.
- Not in this change: the light optics and its responses in a regular width, on each other root, and on a pushed page. The touch response keeps its form of 2026-11-30: a hold of about a tenth of a second sends the ring, and the start of a scroll sends none.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `surface-layers`: the tilt response follows the interface orientation, the hero threads of the Overview root have the band of a tilt, and one Settings switch stops the tilt response, the touch response, and the sensor read.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: the responses object gets the switch and the turn of the gravity vector; the page of the light optics gives the switch to it; the tilt math gets the turn.
- `Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift` and the String Catalog: the switch row in English and Russian.
- `App/NativeLightOpticsMotion.swift`: the reader gives the interface orientation with each sample.
- The switch is one Boolean value in the device preferences (`UserDefaults`). No stored format of a book changes.
- The privacy manifest and the usage descriptions do not change: the device motion read needs no permission, is not a required-reason API, and collects no data. A privacy review of the change records this.
- No new dependency.
