# Motion review method

## Evidence before verdict

Inspect the affected code path and its contract before choosing scenarios.
Trace state changes, stable identity, animation scope, async results, and cleanup.
A confirmed source defect can be reported without a device when the failure
follows directly from code. Clearly identify that evidence and the trigger.

For behavior that depends on rendering or input, run the relevant flow when the
authorized environment supports it. Use synthetic data and record the runtime,
device or Simulator, input, accessibility settings, and result. Keep captures in
ignored local output. Use the [AXe skill](../../axe/SKILL.md)
to operate each dedicated Simulator. Restore changed settings.

## Frame review

1. Capture the current interaction in both directions. Repeat the same action
   on the same data after each change. Include a slow drag, release, immediate
   reversal, or rapid second tap as applicable. Capture Reduce Motion separately.
   Include the first stable view and the settled result. Use a new output folder
   for each run. Use a local Python environment with Pillow and the `ffmpeg`
   and `ffprobe` commands for the full sequence.

   ```sh
   python3 .agents/skills/ios-motion-review/scripts/review_frames.py \
     .local-output/motion/phone.mov .local-output/motion/phone-01
   python3 .agents/skills/ios-motion-review/scripts/review_frames.py \
     .local-output/motion/pad.mov .local-output/motion/pad-01
   ```

2. Read `frames.csv` and the numbered sheets in order. Each cell shows the
   decoded frame index and its presentation time. `interval_ms` is the time
   since the previous frame. The delta is the mean absolute RGB difference
   between adjacent thumbnails. It helps locate a change. It cannot grade the
   transition. Check the source at full size for a seam, clipping, a skipped
   state or an exposed amount. Use `--crop X Y WIDTH HEIGHT --width 260` with
   encoded pixel coordinates for small details. The older `motion_frames.swift`
   samples the timeline and only gives a quick overview.
3. Track one anchor in the local viewport. Divide its travel by the total
   distance between the two endpoints. Compare forward and reverse frames at
   equal progress. Check for a jump at the turn, empty frames, duplicated
   labels, and an unwanted second settle. Keep differences that the contract
   requires, such as the return shape of Upcoming. For a timed response,
   compare presentation times from the input. Keep the two device results
   separate. Identify any missing interval. Simulator video cannot prove
   physical frame pacing, haptics, or VoiceOver speech.
4. Check the latest data, selection, actions and accessibility values after
   interruption. Repeat with hidden amounts for financial content. Report the
   exact recording path, frame interval, and observed outcome for each fix.

## Evidence classes

Classify evidence separately:

| Evidence | What it can establish |
| --- | --- |
| Contract and code | Required behavior, state ownership, API use, identifiable failure paths |
| Executed unit or interaction test | The exact assertions and scenarios that ran |
| Screenshot | Visible layout, final presentation, and inspectable rendering |
| Interactive run or recording | Observed sequence, continuity, interruption, and recovery on that runtime |
| Assistive technology check | Spoken semantics, focus, and equivalent operation actually exercised |
| Device feedback or profiling | Haptics or measured performance on the named device and configuration |

## Select scenarios by risk

Start with the ordinary transition and its final state. Add relevant interruptions:
repeat the trigger quickly, reverse or cancel a gesture, change period or space,
dismiss the task, resize the iPad window, or leave and return to the application.
Check that a delayed result or completion cannot replace a newer state, revive a
closed task, duplicate an operation, or announce a canceled action as successful.

Review financial meaning separately from motion. Verify that calculation and
save/apply logic do not depend on the effect finishing. Exact final values,
source records, and actions remain correct when animation is suppressed or
interrupted. Distinguish valid zero, missing data, stale data, and partial failure
using the affected domain contract.

Use DESIGN.md section 10 with Reduce Motion enabled: the motion table and the
owner decision on springs (a soft spring with no overshoot for figures, chart marks, layout, and sheets; only selection indicators and the goal-reached moment use a small bounce of about 0.1). Report other overshoot as a defect. Check
the affected surface's readability with material and contrast settings. Report any
gradient or decorative loop that a screen adds as a defect (launcher material
studies have a separate scope); chart marks remain stable. The aurora of the
[Lumen foundation](../../../../docs/design/overview-visual-foundation.md) is the one
permitted gradient and loop: only `Sources/VeyrandiUI/DesignSystem` draws it, and
that document owns its motion and its Reduce Motion state.
Focus, spoken values, and keyboard or menu equivalents carry the same meaning as
touch movement. Read [ios-accessibility](../../ios-accessibility/SKILL.md) for
those checks rather than treating reduced motion as the whole accessibility audit.

For gesture, haptic, focus, or adaptive checks, read
[native UI quality](../../ios-build-test/references/native-ui-quality.md).
For async ownership and lifecycle issues, read
[Swift boundaries](../../ios-build-test/references/swift-boundaries.md).

## Evaluate quality without invented standards

Look for movement that obscures meaning, repeats unnecessarily, delays actions,
loses the source/destination relationship, or competes with another effect.
Native feedback and necessary system transitions are valid exceptions to broad
frequency heuristics. Inspect the actual case before suggesting less motion.

Assess API availability against the installed SDK and configured target. Check
custom transitions for stable identity and a bounded animation scope. Use
[SwiftUI guidance](../../swiftui-expert-skill/SKILL.md) for API details and
trace analysis when profiling is requested. Treat frame rate, GPU cost, power,
and perceived smoothness as unverified until suitable evidence exists.

Classify a correctness or accessibility failure by its user impact. A style
suggestion needs a reason and an observable comparison; it is not a blocking
finding merely because it differs from a preferred duration or spring.

Finish when the requested transitions and their relevant failure paths are
accounted for. State what was inspected, executed, and left unverified. Route a
new design decision to [ios-motion-design](../../ios-motion-design/SKILL.md);
code remediation belongs to an authorized implementation task.

## Subtract or reduce request

Use this mode only when the request explicitly asks to remove or reduce motion.
It does not change an ordinary review, where the rules above apply. The result
is a removal plan.

In this mode, each custom effect must show its purpose to stay. "It is already
there" and "it looks good" are not reasons. Native controls, navigation, keyboard,
and system transitions are out of scope. List each custom effect with its
`file:line`, then decide it with the first branch that applies. Record that branch.

1. An owner decision in DESIGN.md section 10 or section 5 (for example the Over
   time rise, the scrub lens, the ink bleed, the frost reveal, the digit roll, the
   Saved checkmark, goal reached, or the card height): Kept, with the citation. A
   change to it is an owner question, not a finding.
2. Functional data animates again on a first view, a tab return, a refresh, or a
   visit: Remove. Cite the "replays nothing" rule in
   [section 5](../../../../docs/design/spec/05-cash-flow-and-chart-language.md)
   and the Amount update and Budget rows of the section 10 motion table.
3. A spinner, skeleton, or empty state for data that the spec does not call slow:
   Remove. Only slow data shows the neutral loading state (the Period/filter row
   of the section 10 motion table). The Difference card static placeholders and
   the Thinking Orb and scan sweep processing indicators are not in this branch.
4. No purpose from [ios-motion-design](../../ios-motion-design/SKILL.md) "Select
   the motion": Remove.
5. A slide or scale where a fade carries the same meaning: Reduce.
6. Otherwise: Kept.

Reduce means a smaller version of the same motion, never a different animation:
a slide or scale becomes an opacity fade on `Motion.fast` or `Motion.short`.
`Motion.reduced` is only for Reduce Motion. If the smaller version no longer
carries the purpose, remove the effect.

Before each removal, check what depends on the effect. Use
[animation-advanced](../../swiftui-expert-skill/references/animation-advanced.md)
for API details.

- Opacity or offset gated on a state flag set at appearance: remove the start
  state with the animation, or the view stays hidden.
- `Task.sleep` sized to a motion token: remove the wait with the effect.
  `NativeOverviewDailyChart.revealColumns` is the reference pattern: it can be
  canceled, and its `defer` restores the final state.
- A completion that sets focus or state: move that work into the action.
- A layout animation or `matchedGeometryEffect` that hides a layout jump: keep
  it and report the jump.
- UI tests or snapshots that wait for a duration.

Report one `Location | Before | After | Why` table, where Why is the deciding
branch. Order the rows: remove, reduce, then mechanism, origin, interruption, and
accessibility findings for the effects that stay. A Kept list is required: 2-5
effects that you considered and kept (all of them when fewer exist), each with
its purpose or owner decision. For the implementation task, name the
verification: `rg` finds no reference to each removed symbol, token use, or
transition name, and the affected snapshot and UI tests pass through
[ios-build-test](../../ios-build-test/SKILL.md). Confirm the intended frame rate
of each custom `TimelineView` or `CADisplayLink` driver before you report pacing.
Get a measurement through the
[trace recording](../../swiftui-expert-skill/references/trace-recording.md) and
[trace analysis](../../swiftui-expert-skill/references/trace-analysis.md)
references.
