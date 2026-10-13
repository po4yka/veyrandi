# Design

Use the existing self-contained HTML, action router, integer-cent ledger, review state,
and handoff. One worker at a time edits `root-screens.html` in an isolated worktree;
the parent reviews each group, runs the checks, and commits the group on main.
Finding IDs (BL, MA, MI, OQ, PR) refer to the 2026-10-12 taste audit report.

## Owner decisions (2026-10-12)

1. **Chrome masks (OQ-1).** An alpha mask that fades system chrome, such as the scroll
   edge band or a sheet bottom fade, is not a content gradient. Content surfaces keep the
   no-gradient rule.
2. **Secondary percents (OQ-2).** Outside the full category views, a percent on a
   secondary line, a caption, or a change label shows whole percents. The accessible value and the detail keep the exact value.
   Parts of one total add up to 100% (largest remainder).
3. **Tile figures (PR-1).** Compact Overview tile figures use the system font, semibold,
   with tabular figures. Geist stays on the lead hero figure and the summary sentence.

## Scenarios

1. **Overview and rows.** Default entity marks are flat; die-cut marks show only under a
   review key. Upcoming shows the compact list; the runway shows only under a review key.
   A planned row has no inline Record button; Record payment is in the row menu, the
   leading swipe, and the occurrence sheet; one planned secondary line matches the
   calendar artifact. The Overview Categories header shows no total that the sentence
   shows. The Net worth tile uses the term Difference or omits the repeat. A New mark
   shows visible text. The sync conflict shows a symbol, not a bare dot. Tile footers
   have no decorative calendar glyph. Tile figures use the system font. The empty
   period sentence and button use "Add a record", as do the other artifacts.
2. **Planning, Capital, Analytics.** The over state shows the budget overshoot once in
   the lead, and the envelopes figure has its own name. Subscriptions show one yearly
   figure with known price changes everywhere. Each item has one owner block. Capital
   shows each total and the as-of date once. Analytics shows no share insight that the
   Categories list already shows. A repeating rule shows a state word only when it is
   not Active. The pace chart has no area fill. The month grid uses the calendar
   artifact's sheet shell.
3. **Records and fixtures.** A total that includes a converted record shows the
   approximate sign in the Transactions summary, Select, the Overview hero, and the
   Categories total; a converted row amount and the detail agree. The original amount
   has a sign. One rate direction at fixture precision. Russian wording and dates are
   consistent. Fixture names do not repeat category words; template amounts match the
   plan; the subscription fixture includes a yearly plan, a trial, a pause, and an end.
4. **Copy.** The fact card reads as plain words and moves its rule note to the detail.
   The app layer has no reviewer-style text.

## Validation

For each finding, observe a failing regression in `tools/tests/` before the fix and a
passing one after it. The Node harness proves generated text, labels, and routed
actions; it does not prove layout, color, or focus. Run the related existing test
modules and the full Python suite before each commit, strict OpenSpec validation, and
`./tools/check.sh` at the end. Record actual outcomes in `evidence.md`. Browser
rendering is attempted once at the end; if the browser is not available, name the
unrun checks.
