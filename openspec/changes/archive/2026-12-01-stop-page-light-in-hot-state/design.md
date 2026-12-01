# Design

## Context

`LumenPageBackdrop` computes one value, `animated`, from the function `LumenLoop.runs`. The old light, the page of the light optics, the cards, and the responses all read that value. `LumenLoopGate` gives the same conditions to a hero loop and adds the thermal state through `LumenLoop.Hero`.

## Goals / Non-Goals

**Goals:**

- The page light draws no new frame in a serious or critical thermal state.
- One rule for the page light and a hero loop.

**Non-Goals:**

- A lower frame rate or a cheaper form of the light in a fair thermal state.
- A stop of motion that an event starts.

## Decisions

- The type `LumenLoop.Conditions` holds the six stop conditions and replaces the function `LumenLoop.runs` and the type `LumenLoop.Hero`. After this change the two rules are equal, so two would be a copy. The rule is a type, because the lint limit of a function is five parameters.
- `LumenPageBackdrop` holds the thermal state next to Low Power Mode and reads it again at `ProcessInfo.thermalStateDidChangeNotification`. No other type decides if the page light moves, so the cards and the responses need no change.
- The limit is `LumenLoop.isHot`: serious or critical. It is the limit of a hero loop.
- The light stops and does not fade or hide. `LumenLoop` keeps the time of the loop, so the light continues from the same frame, as it does after a sheet.
- No DEBUG argument sets the thermal state. The unit test covers the rule. For the check of the whole path, `notifyutil` in the Simulator sets the thermal pressure level of the system, and the app gets the state and its notification as on a device ([testing](../../../../docs/testing.md#lumen-hero-kit-coverage)).

## Risks / Trade-offs

- The state can change between fair and serious at an interval of minutes. The light then stops and starts. The light moves slowly, and it continues from the same frame, so the change is small.
- The first frame of a page can move before the page reads a hot state. The state is read when the page is made, so this does not occur in the current code.
