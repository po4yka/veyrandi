# Motion review method

## Evidence before verdict

Inspect the affected code path and its contract before choosing scenarios.
Trace state changes, stable identity, animation scope, async results, and cleanup.
A confirmed source defect can be reported without a device when the failure
follows directly from code. Clearly identify that evidence and the trigger.

For behavior that depends on rendering or input, run the relevant flow when the
authorized environment supports it. Use synthetic data and record the runtime,
device or Simulator, input, accessibility settings, and result. Keep captures in
ignored local output. Review changes in motion with a recording or an interactive
run; still images support layout and contrast inspection only.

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
gradient or decorative loop on an app surface as a defect, because Veyrandi uses
none there (launcher material studies have a separate scope); chart marks remain
stable.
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
