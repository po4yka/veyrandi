# Design reviewer calibration results

Each entry records one run of `tools/design_review_eval.py` (see the `design-review` skill, Calibration).
Add a dated entry after a change to the judge's rubric, model, or cases.

## 2026-11-03: subscription-costs-keys

- Judge: the `design-reviewer` rubric, run as two separate read-only reviewer subagents on Claude Opus 5.5,
  one per unlabeled folder, with screenshots and page source only.
- Result: recall 1.0 (4 of 4 owner-confirmed defects found in the defect folder), 0 false positives in the
  clean folder.
- Scorer fix found by this run: the first scorer missed a quoted hit because of punctuation and matched a
  different finding about the same block. It now compares words and uses a 6-word probe.
- Harness fix found by this run: the case views scrolled by a translated label, so the Russian shots did not
  scroll. The views now look up the label through `tr()`.
- The judge also reported findings outside the case on both revisions: the What if reassurance footer, the
  scope shown twice in the lead sheet, the palette tint on the planned series, a bold-month threshold that
  differs from the chart recipe, and month names fixed in copy keys. They are owner questions, not scored.
