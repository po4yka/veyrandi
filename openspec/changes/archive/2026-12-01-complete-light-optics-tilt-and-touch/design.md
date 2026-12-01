# Design

## Context

`LumenOpticsPage` holds one `LumenOpticsResponses` object for the Overview root in a compact width. The object gets gravity from `NativeLightOpticsMotion` in the App target and keeps two filtered angles and the last touch. Each shader of the light, each card, the hem, and the band of a hero (`LumenHeroTilt`) read that one object from the environment. `LumenOpticsResponses` calculates the angles from gravity in the axes of the device, so the result is correct only in the portrait orientation.

## Goals / Non-Goals

**Goals:**

- One Settings switch stops the tilt response, the touch response, and the sensor read.
- The same tilt gives the same result in each interface orientation.
- The contract and the records state that the hero threads of the Overview root have the band of a tilt.
- A check of the tilt on the Simulator, which has no motion sensor.

**Non-Goals:**

- The responses in a regular width, on each other root, and on a pushed page: those surfaces have no light optics.
- A change of the touch gesture.
- A value that tells if the tilt is live (the shortcut of the hero band in ADR 0019 stays).

## Decisions

- **The switch is a device preference.** One Boolean in `NativeDevicePreferences` (`UserDefaults`), read through one property. The motion sensor is a property of the device, so the choice is for the device. The alternative, a field of the appearance preferences beside `haptics`, changes the stored format of those preferences: each development book would then fail to open its appearance, because the pre-release policy permits no decoder for the old format.
- **The responses object has the switch.** `LumenOpticsPage` reads the preference and sets `isOn` on its responses object. With the switch off the object starts no reader and takes no touch, so a card, the hem, and the hero band need no check of their own. The alternative, no responses object in the environment while the switch is off, was rejected: the page and each card share the profile table of the light through that object, and without it each card calculates the table again.
- **The reader gives the interface orientation, and the responses turn gravity.** `NativeLightOpticsMotion` reads the orientation of the active window scene for each sample and gives it with gravity. `LumenOpticsResponses` turns the gravity vector about the screen axis by the quarter turns of that orientation before it calculates the angles. The turn is a pure function with a test (`LumenOpticsResponses.turned`). The rest pose is in interface angles, so it needs no reset at a rotation: an upright device is upright in each orientation.
- **The hero band needs no drawing change.** `lumenHeroBand` reads `lumenOpticsResponses`, and the page gives its motion source to that object, so the band shows on the Overview root since 2026-11-29. The records that say the opposite are corrected.
- **A DEBUG argument holds a tilt.** `-overview-probe-tilt <radians>` holds a fixed sideways tilt on the Overview root while the responses run. It follows the switch and the stop conditions, so the Simulator can show that the switch removes the band.

## Risks / Trade-offs

- The signs of the turn for the two landscape orientations come from the Core Motion axes and have a unit test, but no Simulator can check them. The owner checks them on the device.
- The reader looks for the active window scene 60 times each second while the light moves. The set of scenes has one or two members.
- The switch shows on each iOS device, also on an iPad in a regular width, where no surface has the responses yet. The Haptics switch has the same property on a device with no haptic engine.
- `LumenOpticsPage.swift` is also changed by the work on the cost of the page light. The edit there is small: one environment value, one condition, and the DEBUG hold.
