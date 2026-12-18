---
name: ios-motion-design
description: Plan native SwiftUI motion for Veyrandi on iPhone and iPad. Use when selecting transitions, gesture feedback, chart updates, or animation opportunities; produce a motion plan before implementation. Not for a review of implemented motion; use ios-motion-review.
license: PolyForm-Noncommercial-1.0.0
---

# Native motion design

Read [DESIGN.md](../../../DESIGN.md), especially the affected flow and motion
table. Keep owner decisions separate from design defaults and new proposals.
The result is a bounded motion plan. Implementation follows the authorized
spec update; this skill does not turn a design request into code changes.

## Plan continuous motion

Use [section 10](../../../docs/design/spec/10-motion-and-feedback.md#continuous-motion)
for every changed interaction. Identify the object that stays visible, its stable
key, the exact data source, and the input that moves it. For a drag, map distance
to the intervals of each property. For a tap, identify the current presentation
and the new target. Sketch the result of a reversal at 10, 30, 50 and 90 percent.
Keep identity and data ownership separate. Never run a second animation to catch
up with the finger.

Before implementation, choose an ordinary and an interrupted path on iPhone and
iPad. After each iteration, use [motion review](../ios-motion-review/SKILL.md)
on both recordings. Check the affected path again after each correction.

## Select the motion

Read the [native crosswalk](references/native-crosswalk.md) before you select a
mechanism. Reuse the type that it lists for the row. Do not build it again.

Inspect the current state transition and native control behavior first. For
each candidate, identify its purpose: preserve context, show selection, explain
changed data, or confirm a completed action. Also consider leaving it immediate.
Frequent use calls for restraint. It does not require removing useful native
feedback, keyboard transitions, or direct gesture response. Apply the frequency
gate of [DESIGN.md section 10](../../../docs/design/spec/10-motion-and-feedback.md)
to new custom motion only: give each candidate its frequency row first.

Before you select, sweep the affected flow for motion seams: a conditional view
insertion with no `.transition`, a `List` insert or delete outside an animated
state change, a custom `ButtonStyle` with no pressed state, and the empty,
success, and loading views. For a changed value, use
[ios-amount-display](../ios-amount-display/SKILL.md). The sweep is done when each
seam class has a `file:line` candidate or is cleared.

Prefer native navigation, sheets, controls, and gesture behavior. Add custom
motion when it serves a purpose that those mechanisms do not cover. Avoid
stacking a custom press effect on feedback already supplied by a native control.
Gesture release physics waits for a custom gesture that settles on release; a
velocity-seeded spring needs a new motion token, which is an owner question.
Use [vocabulary.md](references/vocabulary.md) when describing custom behavior
or comparing alternatives. For custom motion, a gesture, or a unique element,
first study interaction references on the 60fps MCP server (and related screens
on Mobbin). Follow [design reference research](../design-review/references/design-research.md);
a reference informs the plan and does not replace the purpose test above.

For each selected effect, specify:

- Trigger, affected state, stable identity, start and final presentation.
- User purpose and expected frequency; why motion is useful here.
- Native mechanism and API availability in the selected SDK and deployment target.
- The token by its identifier in `Sources/VeyrandiUI/Motion/Motion.swift`, for
  example `Motion.settle()`, `Motion.select`, or `Motion.fade`, not a raw number.
  Call `withAnimation` in the synchronous action; start a `Task` only for long
  work after it.
- Interruption, rapid repeat, gesture reversal, cancellation, and task exit.
- Reduce Motion behavior and the meaning available without movement or haptics.
- An observable acceptance scenario and the evidence needed to assess it.

Scope animation to the affected state. Use the settle curve for a change of
position or size. Keep the small bounce for a selection indicator and the
confirmed goal finish. Keep the native transition of a sheet. For press,
scroll, and light behavior, follow the
[Lumen foundation](../../../docs/design/overview-visual-foundation.md#motion).
Test the visible geometry during reversal. A different duration alone cannot
correct a missing frame or a change of view identity.

## Signature moment

A signature moment is the one custom interaction that a person would describe to
a friend. It comes from the product meaning. A flow has at most one. DESIGN.md
section 10 already decides the goal-reached moment; follow it, and do not
restage it. Plan a new signature moment as a storyboard:

- The trigger and the state change that it shows.
- Two or three beats. Each beat has one main moving element and a timing
  proposal.
- The haptic, if any: DESIGN.md section 10 plays one haptic for each result,
  not one for each beat.
- The final state, which the person can read without the motion.
- The Reduce Motion equivalent and the meaning without haptics.

Record native motion on the
dedicated Simulator with `xcrun simctl io <device> recordVideo <file>`, which Xcode
supplies, into `.local-output/`. Stop it with SIGINT (Control-C or `kill -INT` on
that process); a hard kill damages the file. To get frames, run the project tool:

```sh
swift .agents/skills/ios-motion-design/scripts/motion_frames.swift <video> .local-output/motion/<name> [--fps N] [--from SECONDS] [--to SECONDS] [--columns N]
```

It writes one PNG for each frame and `sheet.png`: the frames in reading order, with
the time below each. One run writes at most 60 frames: select the transition with
`--from` and `--to`. Read `sheet.png`. The sheet proves the order of the beats, one
main moving element per beat, motion only where the state changes, and no jump when
a live state repeats. It does not prove frame pacing, haptics, or spoken output.

## Preserve product meaning

Financial rules compute exact results independently of the visual transition.
Actions and accessibility receive the final value immediately. Saving, applying
an AI package, or deleting a record never depends on animation completion.
Canceling a visual effect does not undo a confirmed financial operation.

Keep chart scope, period, units, selection, and source relationships clear while
data changes. AI preview motion can highlight a proposal; saved feedback follows
actual success. Preserve readable before/after values and unresolved states.

Follow the DESIGN motion table for reduced motion. Use the existing Lumen
gates for light and chart loops. Add no decorative loop to a screen.
Keep financial text and chart marks stable. Plan for resizing, background/foreground changes,
and dismissed tasks without stale callbacks or repeated success feedback.

## Load only the affected references

- Custom SwiftUI execution or API selection: use
  [swiftui-expert-skill](../swiftui-expert-skill/SKILL.md) and its relevant animation
  references. Liquid Glass work also uses its material reference.
- Assistive behavior, readable surfaces, and equivalent actions: use
  [ios-accessibility](../ios-accessibility/SKILL.md).
- Touch, pointer, keyboard, haptics, navigation, or adaptive interaction: read
  [native UI quality](../ios-build-test/references/native-ui-quality.md).
- Async updates, lifecycle tasks, or presentation/domain state boundaries: read
  [Swift boundaries](../ios-build-test/references/swift-boundaries.md).
- Executed validation: use [ios-build-test](../ios-build-test/SKILL.md).

Deliver at most 5 selected effects per flow, ordered by leverage, with justified
immediate states, acceptance scenarios, and unresolved choices. Also deliver a
required Rejected candidates list of 0-5 items, each with the purpose or gate
question that removed it, in the format of the rejected rows in
[shader motion research](../../../docs/design/shader-motion-research.md).
"Nothing survives" is a valid result. Label code inspection, visual observation,
assistive technology checks, and device profiling separately. A proposed plan proves none
of these runtime behaviors.
