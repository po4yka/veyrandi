# Design

## Context

The record `docs/design/lumen-elements-spectrum.md` has the audit, the geometry, the color, the motion, the states, and the owner decisions of the spectrum. The integration plan `docs/design/lumen-elements-integration.md` has the order, the shared kit, and the gates. This document records only the decisions of the build.

## Decisions

1. **One grouping, with no new function.** `NativeOverviewProjection.chartCategoriesIfAvailable` already gives the four largest categories and Other to the category strip, the Flow chart, the cash flow list, and the hero current. The spectrum calls the same function. A test holds that the spectrum groups are the values of that function. The whole percent of a label is `compactPercent` of those values, which adds up to 100.
2. **The math has no view and no platform condition.** `LumenSpectrumLayout` is the lab layout with form A only. It takes thread counts from `LumenHeroThreads.split(_:into:least:)` with a least count of one. Host tests reach it.
3. **The kit owns the band, the loop, and the paint.** The thread layer has `.lumenHeroBand(across:)` with the part of the width that the bundle has. The band limit is `LumenHeroBand.limit`; the owner answer of 2026-11-29 (25 % for each hero bundle) replaces the separate band of the spectrum on the glow layer. The glow layer is below the thread layer. The light is in its own canvas in `LumenHeroClock`.
4. **One front of light for each group**, as the owner selected. It is a soft window on the body and the threads of a group. The kit run (`LumenThreadPaint.run`) is one light for one thread; the spectrum does not use it, and it uses the colors and the strengths of the kit paint.
5. **Soft threads.** A body under each group, a strength that grows from the prism to the head, and two strong edge threads.
6. **States in one enum.** `shares`, `hidden`, `incomplete`, `negative`, and `empty` select the form. Increase Contrast, an accessibility text size, and a slope of one or more select the solid band or the ranked list from the environment and the layout.
7. **A period change** moves each thread point from its old place to its new place with the settle curve over `Motion.long`. The points of the threads are one animatable vector, so an interrupted change starts from the places on screen. A thread takes the color of its new group at the start of the change. With Reduce Motion the change is a fade.
8. **The action.** A label is a `NavigationLink` to the records of its category. A tap on a group in the canvas opens the same route with `ShellState.open`. A hold of 0.25 s, then a drag, moves the focus with `nativeScrubHaptic`.

## Risks

- The loop cost has no device trace. The Simulator meter of the lab gave 9.7 % to 12.5 % of one core for the same drawing.
- The band shows only with a tilt source. The Analytics root has none today, as the kit note states for the Overview root.
