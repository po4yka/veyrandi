# Fix the render audit script

## Why

The 2026-10-14 design audit lists false positives and blind spots of `render-audit.js` (section "Render audit script: false positives and blind spots"). The script reports a control as small when its hit region is an `::after` box that is given by `inset` or by `transform: translate(...)`, reports visually hidden text as clipped, and reports content that scrolls under floating chrome as an overlap. It counts controls behind an open sheet as visible. It does not measure SVG text. It has no check for a word that wraps mid-word or for the literal text "undefined" or "NaN". Reviewers must filter these results by hand, and two real defects (PC-01, AS-7) had no check.

## What Changes

- Read the hit region of a `::before` or `::after` box from its containing block, with `inset` offsets and a `translate` transform.
- Skip visually hidden text (a box of about 1 px that clips) in the clipped, text-overlap, and small-text checks.
- Do not report an overlap between content in a scroller and floating chrome (a tab bar, a glass toolbar, a docked bar, a sticky composer), nor between content and a sticky header in the same scroller.
- When a modal dialog or sheet is open, count only the controls inside it. Report the number of animations that still run, because a sheet that still slides in has no controls in the frame.
- Measure SVG text in rendered points for the small-text check.
- Add the checks `word-break` (a word whose letters span two lines) and `bad-value` (the literal text "undefined" or "NaN").
- Update `references/render-check.md`, the tests, and the skill lock hashes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. This change edits a review script of a skill, its reference, and its tests. It changes no product behavior or workflow contract; skip_specs applies.

## Impact

Only `.agents/skills/ios-html-mockup/scripts/render-audit.js`, `.agents/skills/ios-html-mockup/references/render-check.md`, `tools/tests/test_mockup_review_scripts.py`, `tools/tests/render_audit_dom.cjs`, the `ios-html-mockup` entry of `skills-lock.json`, and this change. No mockup, DESIGN.md, Swift code, or dependency changes.
