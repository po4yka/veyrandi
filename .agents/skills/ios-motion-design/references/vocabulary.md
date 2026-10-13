# Motion vocabulary

Use these terms to describe a testable state change. They are working definitions
for Veyrandi, not timing standards or requirements to use a particular API.

| Term | Meaning and design question |
| --- | --- |
| Trigger | The event that changes state. Is it user intent, a result, or decoration? |
| Transition | A change between presentations, including insertion or removal. What remains understandable throughout? |
| Continuity | A visible relationship between the old and new context. Can the person identify the same record or selected item? |
| Identity | The stable identity of a model or view across updates. Does a new amount preserve the record's identity? |
| Interpolation | Intermediate visual values between endpoints. Which properties should change, and which must remain readable? |
| Easing | How progress changes over time. Is the response appropriate to entering, leaving, or direct manipulation? |
| Spring | A response that settles toward a target. Tune perceived pace and overshoot together; settling time can differ from a duration parameter. |
| Overshoot | Movement beyond the final target before settling. Veyrandi allows it only for selection indicators and the goal-reached moment, at about 0.1 (DESIGN.md section 10). |
| Retargeting | Changing the target while motion is in progress. Does a rapid second action continue from the current presentation coherently? |
| Interruption | Another event stops or replaces an effect. Does the latest valid state win without a jump or stale result? |
| Direct manipulation | Presentation follows the gesture. Does release, reversal, or cancellation preserve the intended state? |
| Stagger | Related effects start at different times. Does it help grouping without delaying information or actions? |
| Phase or keyframe | Defined stages or intermediate targets. Is the sequence necessary, interruptible, and local to its purpose? |
| Feedback | Visible, spoken, or tactile confirmation of a state. Is it tied to the actual result and understandable without a second channel? |
| Lifecycle | Visibility and task/application activity. What stops when the surface disappears or becomes inactive? |

## Veyrandi examples

- Dashboard reorder uses direct manipulation and stable block identity. On release
  it can settle into place. Menu, keyboard, and VoiceOver actions reach the same
  arrangement. Reduced motion keeps the destination clear.
- Cash flow mode changes preserve period, scope, and exact summary while the
  chart presentation changes. Category selection emphasizes an existing result
  and provides source records; it does not create financial input.
- An amount transition presents a computed result. Its intermediate digits are
  visual only. A rapid period change retargets to the latest valid result;
  accessibility and actions use that final result immediately.
- An AI preview highlights proposed differences while before/after text remains
  readable. Cancellation dismisses the proposal. Apply feedback describes the
  entries actually saved, including unresolved entries after partial failure.

## Native mechanism selection

Use scoped `withAnimation` or value-driven animation for a state update. Consider
native navigation and presentation before custom geometry transitions. Numeric
content transitions, matched geometry, phases, keyframes, and glass grouping are
options when their purpose and supported API are clear, not a required checklist.
Verify availability with the selected SDK and current deployment target using
[SwiftUI guidance](../../swiftui-expert-skill/SKILL.md) and the local platform
research. A documentation example or SDK symbol is not runtime evidence.

If custom state or async work controls an effect, read
[Swift boundaries](../../ios-build-test/references/swift-boundaries.md). For
gesture, focus, or feedback details, read
[native UI quality](../../ios-build-test/references/native-ui-quality.md).
