---
name: design-review
description: Review a Veyrandi change that touches a screen (an HTML mockup in docs/design/mockups, a SwiftUI view, or String Catalog text) against DESIGN.md, with rendered evidence, before you report the work done. Use after ios-html-mockup or ios-mockup-implementation work, or when asked to review a screen or its design, or when a screen looks generic or AI-generated. Not for a motion audit (use ios-motion-review) or a SwiftUI code checklist (use swiftui-pro).
license: PolyForm-Noncommercial-1.0.0
---

# Design review

A design review checks a changed screen against [DESIGN.md](../../../DESIGN.md) with evidence that you
rendered and operated. Deterministic checks run first; a separate reviewer then judges what a check cannot.
Run it on the change, not on the whole app.

## Procedure

1. **Scope.** Take the diff base from the request. Default: `git merge-base HEAD main`. List the changed
   files with `git diff --name-only <base>` and the untracked files from `git status --porcelain`. Keep
   these paths: mockups in `docs/design/mockups/`, views in `Sources/VeyrandiUI/` and `App/`, and
   `*.xcstrings`. With no changed screen, stop and say so.
   For each screen, name the states that the change affects (address fragment, pushed page, sheet, or
   preview) and the DESIGN.md sections that own them.
2. **Deterministic checks.** Run `python3 tools/screen_text_lint.py --check`. For a changed mockup, also run
   the visual tell gate of the [taste review](../ios-html-mockup/references/taste-review.md#measured-tells). When colors changed, run the color gates in
   [docs/design/AGENTS.md](../../../docs/design/AGENTS.md#verification). Fix each failure before you
   continue; a judge does not replace a failing check. The render audit of
   [render check](../ios-html-mockup/references/render-check.md) also returns an `advisory` list of measured
   tells: confirm each one on the screenshot, then fix it or give it to the judge as input.
3. **Evidence.** For a mockup, run `python3 tools/mockup_shots.py --changed` with `--hash` for each affected
   state and `--setup` for a pushed page. For a native view, render the preview or the Simulator state as
   [ios-mockup-implementation](../ios-mockup-implementation/SKILL.md) step 4 describes. For a native view of a
   state that `tools/parity_check.py` knows, add its accessibility parity report. Keep the output folder path.
4. **Judge.** Give the `design-reviewer` agent the diff base of step 1, the changed screens and states, the evidence
   folder, and the owning DESIGN.md sections. It returns findings with a region and an evidence grade.
   Where no subagent is available, apply its rubric in
   [.claude/plugins/veyrandi-automation/agents/design-reviewer.md](../../../.claude/plugins/veyrandi-automation/agents/design-reviewer.md)
   yourself, in a separate pass after the edits.
5. **Act.** Confirm each finding against the screen before you fix it; a finding from a screenshot only is
   a hypothesis. Fix confirmed findings that are in the requested scope. A finding that needs a new design
   decision goes to the owner. Repeat steps 2 and 3 for the states that a fix touched.
6. **Record.** Put the evidence folder, the findings, and their outcomes in the handoff or the OpenSpec
   evidence.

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
  spacing. Ask the owner about the recurring `.padding(20)` before you record it as debt.
- **S16 Glass on content.** `.glassEffect` on a content surface, not on a control.
- **S17 Copyable value not selectable.** A detail value that DESIGN.md section 6 names as copyable has
  no `.textSelection(.enabled)`, or a hidden value has it. Find the views that have it with
  `rg -n --glob '*.swift' 'textSelection' Sources App Widgets`. Check each copyable value of a changed
  detail page against that list.

## Calibration

Trust the judge in a chain only after it passes the known-answer cases in
[docs/design/review-evals/cases.json](../../../docs/design/review-evals/cases.json): owner-confirmed defects
at one revision and the fixed state at a later one. `python3 tools/design_review_eval.py prepare CASE`
renders both into two unlabeled folders; run the judge once per folder in separate contexts, save its JSON
as `a.json` and `b.json`, then run `python3 tools/design_review_eval.py score FOLDER`. Add a case when the
owner confirms a new class of defect. Rerun the cases after a change to the judge's rubric or model.

To measure whether a skill improves the result, use the with_skill and without_skill runs of the
skill-creator skill; do not add a case kind here. Run each executor in a detached worktree in the system
temporary folder, so the checkout's CLAUDE.md does not also load, and keep the outputs under
`.local-output/skill-evals/`; the without_skill worktree has no copy of the skill under test. Before
grading, run the static gates of step 2 and the render audit of
[render check](../ios-html-mockup/references/render-check.md); a failed gate fails the run. The
`design-reviewer` agent grades each run with its rubric. The owner starts each run; use no permission bypass.

## Completion

Every changed screen has rendered evidence for each affected state at L and xxL, light and dark, English
and Russian (or a stated reason for a missing variant). The lint exits 0. Each finding is fixed, sent to
the owner, or recorded with a reason. The report names the checks that did not run, such as VoiceOver or a
device render.
