---
name: design-review
description: Review a Veyrandi change that touches a screen (an HTML mockup in docs/design/mockups, a SwiftUI view, or String Catalog text) against DESIGN.md, with rendered evidence, before you report the work done. Use after ios-html-mockup or ios-mockup-implementation work, or when asked to review a screen or its design.
license: PolyForm-Noncommercial-1.0.0
---

# Design review

A design review checks a changed screen against [DESIGN.md](../../../DESIGN.md) with evidence that you
rendered and operated. Deterministic checks run first; a separate reviewer then judges what a check cannot.
Run it on the change, not on the whole app.

## Procedure

1. **Scope.** List the changed screens with `git diff HEAD --name-only`: mockups in `docs/design/mockups/`,
   views in `Sources/VeyrandiUI/` and `App/`, and `*.xcstrings`. With no changed screen, stop and say so.
   For each screen, name the states that the change affects (address fragment, pushed page, sheet, or
   preview) and the DESIGN.md sections that own them.
2. **Deterministic checks.** Run `python3 tools/screen_text_lint.py --check`. When colors changed, run the
   color gates in [docs/design/AGENTS.md](../../../docs/design/AGENTS.md#verification). Fix each failure
   before you continue; a judge does not replace a failing check.
3. **Evidence.** For a mockup, run `python3 tools/mockup_shots.py --changed` with `--hash` for each affected
   state and `--setup` for a pushed page. For a native view, render the preview or the Simulator state as
   [ios-mockup-implementation](../ios-mockup-implementation/SKILL.md) step 4 describes. Keep the output
   folder path.
4. **Judge.** Give the `design-reviewer` agent the diff base, the changed screens and states, the evidence
   folder, and the owning DESIGN.md sections. It returns findings with a region and an evidence grade.
   Where no subagent is available, apply its rubric in
   [.claude/plugins/veyrandi-automation/agents/design-reviewer.md](../../../.claude/plugins/veyrandi-automation/agents/design-reviewer.md)
   yourself, in a separate pass after the edits.
5. **Act.** Confirm each finding against the screen before you fix it; a finding from a screenshot only is
   a hypothesis. Fix confirmed findings that are in the requested scope. A finding that needs a new design
   decision goes to the owner. Repeat steps 2 and 3 for the states that a fix touched.
6. **Record.** Put the evidence folder, the findings, and their outcomes in the handoff or the OpenSpec
   evidence.

## Calibration

Trust the judge in a chain only after it passes the known-answer cases in
[docs/design/review-evals/cases.json](../../../docs/design/review-evals/cases.json): owner-confirmed defects
at one revision and the fixed state at a later one. `python3 tools/design_review_eval.py prepare CASE`
renders both into two unlabeled folders; run the judge once per folder in separate contexts, save its JSON
as `a.json` and `b.json`, then run `python3 tools/design_review_eval.py score FOLDER`. Add a case when the
owner confirms a new class of defect. Rerun the cases after a change to the judge's rubric or model.

## Completion

Every changed screen has rendered evidence for each affected state at L and xxL, light and dark, English
and Russian (or a stated reason for a missing variant). The lint exits 0. Each finding is fixed, sent to
the owner, or recorded with a reason. The report names the checks that did not run, such as VoiceOver or a
device render.
