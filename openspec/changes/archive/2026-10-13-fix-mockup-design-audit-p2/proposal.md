# Fix mockup design audit P2 defects

## Why

The 2026-10-12 design audit of `docs/design/mockups/` found visible style drift
and UI/UX problems (P2) across the five artifacts. The P1 defects are fixed in
`fix-mockup-design-audit-p1`. These P2 defects would make a native implementation
copy inconsistent components, unreadable captions, and unclear flows.

## What Changes

- Shared tokens: one secondary-label value and the caption token for financial
  captions in every artifact; Fees moves to olive (owner decision 2026-10-12).
- Root: fix four leaking CSS rules (`.tile`, `.preview-sheet button`, `.seg`,
  `.grp`); one category tile; lead blocks without repeated figures; status labels
  with a symbol; fixed tab bar labels; locale-safe line breaks; detail pages that
  push (owner decision 2026-10-12); a clearer entry form and Ask AI page; iPad
  layouts; the net worth chart at large text; a neutral app lock tile while Off.
- Calendar: the root tile, ring, and grid metrics; 44 pt targets; motion tokens;
  `--tint-text`; EN and RU (owner decision 2026-10-12).
- Widgets: `--tint-text`; the documented row counts; stale bars; accessible Lock
  Screen accessories; the hero figure style; EN and RU.
- Card catalogs: current decision state; consistent privacy labels; review keys
  that match root; no claim of story pages that the catalog does not show.
- Update each handoff or notes panel and add a regression for each fix.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The artifacts apply DESIGN.md and the owner decisions of 2026-10-12. No
production or workflow contract changes; skip_specs applies.

## Impact

HTML mockups, their handoffs and notes, `docs/design/index.html`, the
ios-html-mockup visual-system reference (Fees color), regression tests, and this
change. No Swift, Xcode graph, dependency, persistence, or migration work. The user
authorizes one commit per fix on main. P3 findings are out of scope.
