# Proposal

## Why

The owner asked for the responses of the light optics to a tilt of the device and to a touch on the real Overview root (2026-11-29). They exist only in the DEBUG gallery. The first response that reached the Overview root, a lean of the folds with the scroll speed, was removed because it made the light jump, so each response here must be smooth and must stop with the settings of the light.

## What Changes

- The Overview root reads the direction of gravity from the device motion sensor while its light moves, and the light responds to a tilt: the page light shifts by some points, the sheen of a card rim leans to the side of the tilt, and one wide band of the color of the curtain moves across the front of a card.
- A press on an optical card sends one ring of light from the point of the press through the page light and the cards. The ring starts when the finger has stayed for about a tenth of a second with no move, so the start of a scroll sends no ring. No haptic is added.
- The App target owns the Core Motion reader and gives it to the screen layer through the environment; the reader runs only while the Overview root shows the moving light.
- The motion values stay in memory for the drawing of a frame. They are not stored, logged, or sent.
- Not in this change: a Settings switch for the responses, a response of the hero threads, and the responses in a regular width.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `surface-layers`: the light optics on the Overview root get a tilt response and a touch response, with their stop conditions and their data rule.

## Impact

- `App/NativeLightOpticsMotion.swift` leaves the DEBUG condition; `App/NativeAppView.swift` puts the reader in the environment.
- `Sources/VeyrandiUI/DesignSystem`: the page of the light optics starts and stops the reader, and the card modifier sends the ring of a tap.
- The privacy manifest and the usage descriptions do not change: the device motion read needs no permission, is not a required-reason API, and collects no data. A privacy review of the change records this.
- No new dependency and no stored format.
