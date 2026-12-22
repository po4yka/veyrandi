---
name: ios-motion-review
description: Review implemented SwiftUI motion in Veyrandi for state correctness, interruption, accessibility, and observed quality. Use for animation audits or motion regressions; report evidence and actionable findings without changing code. Not for planning new motion; use ios-motion-design.
license: PolyForm-Noncommercial-1.0.0
---

# Native motion review

Read the affected contract in [DESIGN.md](../../../DESIGN.md) and the current
implementation. Review the requested flow or diff. Preserve unrelated work and
keep source changes outside a review-only request.

Use [review method](references/review-method.md) for scenario selection and
evidence classification. When the request explicitly asks to remove or reduce
motion, use its subtract section. Use the shared
[vocabulary](../ios-motion-design/references/vocabulary.md) when a motion term
needs a precise meaning.

## Check each iteration

Use the [frame review](references/review-method.md#frame-review) for each
change to custom motion. Record a representative affected screen. Record both an
iPhone and an iPad Simulator for continuous motion, or when the iPad layout or input
differs ([DESIGN.md section 10](../../../docs/design/spec/10-motion-and-feedback.md)). Include the
forward and return paths, an interruption and the reduced path. Record the
revision, device, route, input, and frame numbers that support each observation.
A missed tap or a recording that stops before the last frame leaves a gap.
Repeat that path after a correction and keep the earlier evidence separate.

## Assess the transition

Identify the trigger, native behavior, state owner, animated properties, final
state, and user purpose. Check every affected transition for:

- Latest valid state after interruption, rapid repeat, reversal, or cancellation.
- Stable identity, selection, navigation context, and readable exact values.
- Financial operations and final accessibility values independent of animation
  completion; success feedback tied to the actual result.
- Reduced motion with equivalent meaning and usable actions.
- Presentation work and decoration stopping when dismissed, offscreen, or inactive;
  domain operations retaining their approved lifetime and truthful outcome.

Native defaults and useful feedback can remain appropriate for frequent actions.
Assess custom effects by purpose and observed behavior. Timing above an arbitrary
limit, a fade, layout interpolation, or a keyboard-triggered transition is not
by itself a defect. Distinguish a contract violation from a preference for a
different curve. Performance conclusions require suitable measurements.

## Route specialist checks

- API, identity, transaction, or SwiftUI invalidation issue: use
  [swiftui-expert-skill](../swiftui-expert-skill/SKILL.md), then only the applicable
  animation, list, material, or performance reference.
- VoiceOver, Dynamic Type, contrast, or equivalent action: use
  [ios-accessibility](../ios-accessibility/SKILL.md).
- Native gesture, focus, feedback, or adaptive behavior: read
  [native UI quality](../ios-build-test/references/native-ui-quality.md).
- Async updates, cancellation, or lifecycle ownership: read
  [Swift boundaries](../ios-build-test/references/swift-boundaries.md).
- Running a relevant test or diagnosing a build: use
  [ios-build-test](../ios-build-test/SKILL.md).

Lead with material findings. For each, give location, trigger, expected result,
observed or source-proven failure, impact, and the smallest useful correction.
Separate confirmed defects, unresolved evidence, and optional design suggestions.
When no actionable defect is found, state that and list material unverified
scenarios. A build or screenshot alone cannot establish motion, spoken behavior,
device haptics, or frame pacing.
