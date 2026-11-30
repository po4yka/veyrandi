# Design

## Context

The goal ring is one production view, `LumenTileRing`, with one caller, the goal tile of the Overview. The goal page (`NativeGoalDetail`) is a list with no mark and no moment. The Lumen lab has Focus in two forms with host tests: the large form of the goal page and the compact Strip, and the moment "goal reached" with its film shader. [The goal record](../../../docs/design/lumen-elements-goal.md) has the audit, the forms, and the owner selections of 2026-11-29. The shared hero kit gives the thread paint (`LumenThreadPaint`) and the stop conditions of an effect (`LumenLoopGate`).

## Goals / Non-Goals

**Goals:**

- One drawing type for the two forms; the form is a value (`LumenGoalShape`).
- The tile and the page show one percent and one reached state for the same goal.
- The moment plays only for the funding of the person, and it leaves nothing after its pass.
- The lab page `goal` leaves the tree in the same change.

**Non-Goals:**

- A compact form for a widget.
- The date of the reached state: the goal data has no such date.
- A loop on the mark. The current is the one hero loop of the Overview root, and the goal page has no hero loop.
- A new data read. The mark uses the funded share and the target that the tile and the page read today.

## Decisions

- **The math is host code.** `LumenGoalMath` and the fields of `LumenGoalShape` have no platform condition and no DEBUG condition, so `swift test` reaches them. They are the lab math with new names.
- **The paint comes from the kit.** `LumenGoalPaint` holds a `LumenThreadPaint` for the weight of a thread, the ink of a thread with no light, the mood colors, and the glow values. It adds only the parts that the goal has alone: the body under the bundle, the fades of the inner and the edge threads, the bar head, the lens, the target, and the ink strength of a thread with no light. That strength is 22 %, the value of the lab frames that the owner selected, and not the 40 % of the kit: the threads of this mark come together behind the lens, and at 40 % the part with no light is heavier than the part with the light. Increase Contrast takes the value of the kit.
- **The mood is neutral.** The mark takes `arc(.neutral)`, which is the palette tint, and the film takes the three colors of the neutral light. The owner selected this; no code path has another mood.
- **The compact mark animates as a value.** `LumenGoalMark` is `Animatable` over the funded share and the growth of the tile. The tile gives it `lumenTileGrowth` and animates a change with `Motion.settle`, as each other tile chart does. No timeline exists.
- **The compact percent has one source.** The Overview projection computed it in a private place. It moves to `NativeGoalEvaluation.compactPercent()`. The projection calls it and throws as before; the goal page calls `compactPercentIfAvailable()`, so a failure of the percent removes only the lead and the amount rows stay.
- **The trigger of the moment is in the goal page, not in the lead.** The page records the funded share as the funding surface opens. When the surface closes, the page compares: a share below the target before and at the target now gives the moment. The page then scrolls to the lead and tells it to play, because the Assign cash control is one screen below the lead on a phone and a list row that is not on screen gets no update. While the surface is open and until the moment starts, the lead keeps the picture of the recorded share. A lead that the list makes new during that time starts from the recorded share. A change with no open funding surface shows the new state at once. This needs no change of the funding form.
- **The film stops with the conditions of the kit.** The lead takes a `LumenLoopGate`. When it does not run (Low Power Mode, a serious thermal state, the card not on screen), the moment has no film pass.
- **The film shader loses its spectral color.** `lumenGoalFilm` keeps one color path, the three colors of the light.
- **The lead is its own card in the list.** The film crosses the edge of the goal card, so the lead draws its own `lumenCard` in an open row. The amount rows of the page stay as they are: the card has the percent and the mark, and no amount is on the page two times.

## Risks / Trade-offs

- A sync that makes the goal reached while a funding surface is open, with a cancel of that surface, plays the moment for a change that is not the funding of the person. The funding form gives no saved signal to the page; a signal is a larger change.
- A lead that leaves the screen during the moment goes to the still reached state at once.
- The software renderer of a snapshot test draws no shader, so no snapshot shows the film. The film frames come from the Simulator.
- The device trace and the look of the owner on the device are gates of the integration plan that this change cannot close.
