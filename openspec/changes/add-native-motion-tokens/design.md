# Design

## Context

Section 10 of DESIGN.md: Fast 0.12 s, Short 0.2 s, Medium 0.35 s, Long 0.45 s, Reduced 0.1 s, Stagger 0.018 s, the settle curve cubic-bezier(0.22, 0.61, 0.36, 1) for every move without overshoot, and a small bounce of about 0.1 for selection indicators and the goal-reached moment.

## Decisions

- `Motion` is an internal enum in `Sources/VeyrandiUI/Motion/Motion.swift`, platform neutral (SwiftUI only), with `Duration` tokens so `Task.sleep(for:)` and `Animation` share one value. `seconds(_:)` converts a token for `Animation` builders.
- `settle(_ duration: Duration = .medium)` returns `Animation.timingCurve` with the settle control points; `fade` is `easeInOut(duration: short)`; `select` is `spring(duration: medium, bounce: selectBounce)`. `MotionCurve` holds the four control points so a test can compare them.
- The namespace replaces `NativeOverviewMotion` in the same change; the Overview chart keeps its reveal choreography and reads the shared values.
- Public test boundary: the token values and the curve constants in VeyrandiMotionTests. The existing chart and card tests cover the call sites.

## Risks / Trade-offs

- Real-screen tuning may change a value later; it changes in one place.
