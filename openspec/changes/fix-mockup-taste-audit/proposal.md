# Fix mockup taste audit findings

## Why

The 2026-10-12 taste review of `docs/design/mockups/root-screens.html` (checklist in
`.agents/skills/ios-html-mockup/references/taste-review.md`) found one blocker, 18 major,
and 5 minor findings. Converted totals have no approximate sign, figures repeat across
blocks, proposals show by default, ornaments carry no meaning, and labels drift between
artifacts. The audit also left three owner questions. The owner decided them on
2026-10-12.

## What Changes

- DESIGN.md and the visual system record three owner decisions of 2026-10-12: an alpha
  mask on system chrome is not a content gradient; outside the full category views, a
  percent on a secondary line, caption, or change label shows whole percents; compact tile figures use the system
  font, not Geist.
- Root mockup, Overview and shared rows: flat entity marks by default, the Upcoming
  runway behind a review key, Record payment in the row menu and swipe, no repeated
  Categories total, one name for the Difference, visible New marks and sync conflict
  state, no decorative calendar glyph, one Add label, system-font tile figures, and
  copy fixes.
- Root mockup, Planning, Capital, and Analytics: one overspend figure in each place,
  one yearly subscription cost, one owner block for each item, no repeated totals or
  shares, a state word only when a rule is not Active, a pace chart without area
  fills, and the calendar artifact's month sheet shell.
- Root mockup, records and fixtures: approximate signs on converted totals and rows, a
  signed original amount, one rate direction, Russian wording, fixture names and
  amounts, and a subscription fixture that shows the cost views.
- Update the root handoff and add a regression test for each finding.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The artifact applies DESIGN.md and three recorded owner decisions. No native
product or workflow contract changes; skip_specs applies.

## Impact

DESIGN.md, the ios-html-mockup visual system reference, the root mockup and its
handoff, the other mockups only where a shared label changes, regression tests, and
this change. No Swift, Xcode graph, dependency, persistence, or migration work.
The owner authorized one commit per fix group on main. Preserve the concurrent
`fix-mockup-design-audit-p1` work in the shared checkout.
