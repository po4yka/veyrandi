# Proposal

## Why

The loop of the page light does not stop when the device is hot. On 2026-11-30 the iPhone 17 Pro Max went to a critical thermal state during one hour of traces of the Overview root, and the light continued to draw 30 frames each second in that state. A hero loop already stops in a serious thermal state; the review of the light optics recorded that the page light does not. The owner asked for the stop on 2026-12-01.

## What Changes

- The loop of the page light stops on each screen while the thermal state of the device is serious or critical. The light stays visible and still, and it continues from the same frame when the state goes below serious.
- On the Overview root the curtain, the light in each card, the tilt response, and the touch response stop with it, and the device motion sensor is not read.
- One rule holds the stop conditions of the page light and of a hero loop. The separate rule of a hero loop goes away.
- Not in this change: the loading pulse of a placeholder, the band of a display unit change, and each motion that an event starts. The DEBUG gallery of the light optics ignores the thermal state, so a trace of it in a hot device stays possible.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `surface-layers`: the page light and the light optics get the thermal state as a stop condition.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: the type `LumenLoop.Conditions` holds the six stop conditions, `LumenPageBackdrop` reads the thermal state, and the function `LumenLoop.runs` and the type `LumenLoop.Hero` are removed.
- The thermal state read is `ProcessInfo.thermalState`. It needs no permission, is not a required-reason API, and collects no data.
- A trace of the Overview root in a serious thermal state now shows the still light. A trace of the moving light needs a device below that state.
- No new dependency and no stored format.
