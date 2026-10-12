# Design

## Decisions

- **Existing audit.** `ShellAccessibilityTests` already runs
  `performAccessibilityAudit` with the hit region type. The skill points to it and
  asks new surfaces to join it; it adds no second audit.
- **Generated map.** The mockup map is generated on demand and not stored, so it
  cannot become stale while other work changes the mockups.
- **Audit in the page.** `render-audit.js` is plain JavaScript with no dependency.
  An automation tool evaluates it in the rendered page. The mockups use
  1 CSS px = 1 pt, and the audit divides by the review scale. It counts an
  absolutely positioned pseudo-element with explicit offsets as part of the hit
  region, the pattern the mockups use to enlarge a glyph. The findings are
  evidence, not a verdict. Running it needs a browser and the owner's permission.
- **Token source.** The parity test reads the design index stylesheet, which
  `test_design_index_palette.py` already keeps equal to the root mockup and
  DESIGN.md section 9. A color set must have a row in `SOURCES`; a missing row,
  a stale row, or a different value fails.
- **Crosswalk.** One table in the implementation skill. A test checks that each
  named symbol is declared in its file, so a rename breaks the test, not the
  guidance.

## Validation

Python unit tests for the two scripts with a stub layout, mutation checks of
both scripts, the parity and crosswalk tests, iOS 26 typecheck of the SwiftUI
patterns, the skill verifier, and `./tools/check.sh`.
