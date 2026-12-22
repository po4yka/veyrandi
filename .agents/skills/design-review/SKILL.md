---
name: design-review
description: Review a Veyrandi change that touches a screen (a SwiftUI view or String Catalog text) against DESIGN.md, with rendered evidence, before you report the work done. Use after SwiftUI screen work or ios-ui-prototype work, or when asked to review a screen or its design, or when a screen looks generic or AI-generated. Not for a motion audit (use ios-motion-review) or a SwiftUI code checklist (use swiftui-pro).
license: PolyForm-Noncommercial-1.0.0
---

# Design review

A design review checks a changed screen against [DESIGN.md](../../../DESIGN.md) with evidence that you
rendered and operated. Deterministic checks run first; a separate reviewer then judges what a check cannot.
Run it on the change, not on the whole app.

## Procedure

1. **Scope.** Take the diff base from the request. Default: `git merge-base HEAD main`. List the changed
   files with `git diff --name-only <base>` and the untracked files from `git status --porcelain`. Keep
   these paths: views in `Sources/VeyrandiUI/`, `App/`, and `Widgets/`, and `*.xcstrings`. With no changed screen, stop and say so.
   For each screen, name the states that the change affects (pushed page, sheet, preview, or launch
   fixture) and the DESIGN.md sections that own them.
2. **Deterministic checks.** Run `python3 tools/screen_text_lint.py --check` and `./tools/lint.sh`, which
   holds the measured tells of the [taste review](references/taste-review.md#measured-tells). When colors changed, run the color gates in
   [docs/design/AGENTS.md](../../../docs/design/AGENTS.md#change-checklist). Fix each failure before you
   continue; a judge does not replace a failing check. Check the advisory tells of the taste review on the
   screenshots, then fix each one or give it to the judge as input. Then search the deleted lines of the
   diff with [removed signals](references/removed-signals.md), and give each remaining hit to the judge.
3. **Evidence.** Render each affected state in a SwiftUI preview (Xcode `RenderPreview`), a snapshot test,
   or the Simulator with the [axe](../axe/SKILL.md) skill. Keep the screenshots in one folder under
   `.local-output/` and keep its path. When the change adds or changes a surface, glass, or the light,
   run the state in the Simulator, also with Reduce Transparency and with Increase Contrast: a
   hosted snapshot draws no glass ([testing](../../../docs/testing.md)). The aurora has a new pattern
   at each launch, so one capture does not show the worst case. For a changed veil, capture the
   state in light and in dark appearance, with at most three launches each, and read the
   secondary text where the brightest part of the aurora is behind it. Report it when no
   capture has that case. Look also for bands in a weak aurora on the
   dark page.
4. **Judge.** Give the `design-reviewer` agent the diff base of step 1, the changed screens and states, the evidence
   folder, the owning DESIGN.md sections, the removed-signal hits, and the stated purpose of the change
   (the request or the backlog item). It returns findings with a region, an evidence grade, and a class.
   Where no subagent is available, apply its rubric in
   [.claude/plugins/veyrandi-automation/agents/design-reviewer.md](../../../.claude/plugins/veyrandi-automation/agents/design-reviewer.md)
   yourself, in a separate pass after the edits.
5. **Act.** Confirm each finding against the screen before you fix it; a finding from a screenshot only is
   a hypothesis. Fix confirmed `introduced` and `regressed` findings that are in the requested scope;
   record `pre-existing` findings as debt unless the request includes them. A finding that needs a new design
   decision goes to the owner. Repeat steps 2 and 3 for the states that a fix touched.
6. **Record.** Put the evidence folder, the findings, and their outcomes in the pull request description.

## Native checklist

For a SwiftUI view, judge these items on the changed code. The SwiftLint rules in
[docs/code-quality.md](../../../docs/code-quality.md#native-design-rules) gate the deterministic cases; these
need a reviewer. Fix a hit in the requested scope, or record it as debt with a reason.

- **S3 Fixed font size.** `.font(.system(size:))` or `.font(.custom(` outside the Geist display styles and
  `@ScaledMetric` symbol sizes. Text must scale with Dynamic Type (DESIGN.md section 11). Find hits with
  `rg -n --glob '*.swift' '\.font\(\.(system\(size|custom\()' Sources App Widgets`. Fix each hit or
  record it as debt. A symbol image sized with a `@ScaledMetric` value is not a hit.
- **S10 Entrance in a reused row.** An `.onAppear` that calls `withAnimation` in a `List` or `LazyVStack` row
  plays again when the row is reused.
- **S11 Timer sized to a Motion token.** `Task.sleep(for: Motion.x)` or `asyncAfter` in a view. Accept it only
  in a cancellable sequence that restores the final state, such as the reveal in `NativeOverviewDailyChart.swift`.
- **S12 Hand-rolled header.** `.toolbar(.hidden)` or `.navigationBarHidden` with a custom title `Text`. Use the
  native navigation title.
- **S13 Success alert.** An `.alert(` whose title reports success. Show the saved state in place (DESIGN.md
  section 10, Confirmed save).
- **S14 Press scale on a full-width row.** `.scaleEffect` tied to `isPressed` in a row style. Rows highlight;
  buttons can scale.
- **S15 Off-scale layout padding.** A `.padding(<number>)` that is not a step of the spacing scale in
  [DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md). Shape insets in charts, such as `.padding(9)` in `NativeOverviewTileChart.swift`, are not layout
  spacing. In a custom view, also check the fixed gaps, row padding, icon sizes, and button metrics of
  the section 9 metrics table; native controls keep their own metrics.
- **S16 Wrong surface layer.** `.glassEffect` on a content surface (a card, a row, a chart, an amount);
  a floating element on a system material fill such as `.regularMaterial`, not on glass; or an opacity,
  material, blur, or gradient that a screen sets for a surface outside `Sources/VeyrandiUI/DesignSystem`.
  The `native_surface_material` lint gates the glass and material cases. Also a hit: glass on glass; a
  veil in a veil; a shadow on a veil; an opaque custom sheet background; glass in a sheet other than
  one primary action with the system glass button style, docked at the bottom; a root without the
  light. A stage 2 screen that keeps its system surface is not a hit (section 9, Stage boundary). The aurora, the lit edge, and the Lumen chart fills and tile
  wash are not hits; only the design system draws them. The layers are in
  [DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light) and the
  [Lumen foundation](../../../docs/design/overview-visual-foundation.md); the
  [surface modifiers](../ios-build-test/references/native-ui-quality.md#controls-and-materials) name the API.
- **S17 Copyable value not selectable.** A detail value that DESIGN.md section 6 names as copyable has
  no `.textSelection(.enabled)`, or a hidden value has it. Find the views that have it with
  `rg -n --glob '*.swift' 'textSelection' Sources App Widgets`. Check each copyable value of a changed
  detail page against that list.
- **S18 System text outside the set.** A changed system-font `Text` that uses a style other than Footnote,
  Subheadline, or Body, a weight other than Regular or Medium, or a text color other than `.primary` or
  `.secondary`. The exceptions and the debt rule are in
  [DESIGN.md section 2](../../../docs/design/spec/02-native-foundation-and-identity.md). Find hits in the
  changed files with `rg -n '\.font\(\.(caption2?|callout|headline|title[23]?)\b|\.(semibold|bold|heavy|black)\b'`.
  Fix a hit in a view that the change touches, or record the reason for an exception.

## Calibration

To measure whether a skill improves the result, use the with_skill and without_skill runs of the
skill-creator skill; do not add a case kind here. Run each executor in a detached worktree in the system
temporary folder, so the checkout's CLAUDE.md does not also load, and keep the outputs under
`.local-output/skill-evals/`; the without_skill worktree has no copy of the skill under test. Before
grading, run the static gates of step 2; a failed gate fails the run. The
`design-reviewer` agent grades each run with its rubric. The owner starts each run; use no permission bypass.

## Completion

Every changed screen has rendered evidence for each affected state at the normal and one larger
text size. Add dark appearance, Russian, or another variant when the change can affect it
([local checks](../../../docs/testing.md#select-local-checks)). A changed surface also has the Simulator
renders of step 3. The lint exits 0. Each finding is fixed, sent to
the owner, or recorded with a reason. The report names the checks that did not run, such as VoiceOver or a
device render.
