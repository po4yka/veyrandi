# Fix mockup design audit P1 defects

## Why

The 2026-10-12 design audit of `docs/design/mockups/` found seven defects that
break an accepted DESIGN.md owner decision or make app content unreadable. A
native implementation that reads these mockups would copy the defects.

## What Changes

- Root: show one space by default. Switching, New space, and Join move to a
  review-only "Persisted spaces" scenario for the later change (DESIGN.md §3).
- Root: remove the Harbor middle and pale cover colors (DESIGN.md §9).
- Root: open the AI change preview as a large sheet with a pinned footer,
  locked per-change results, and Done (DESIGN.md §7).
- Root: use the dark mark ink on dark sticker chip tiles (DESIGN.md §9, contrast).
- Card use cases: tag chip kinds and chip counts that the owner did not accept
  as not accepted (DESIGN.md §4 and §9).
- Widgets: keep empty income markers empty in the tinted look, and make the
  Control Center Add glyph readable in light appearance.
- Update each affected handoff or notes panel and add a regression for each fix.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The artifacts apply the accepted rules in DESIGN.md. No production or
workflow contract changes; skip_specs applies.

## Impact

Only the HTML mockups, their handoffs and notes, Python/Node/Chrome regression
tests, and this change. No Swift, Xcode graph, dependency, persistence, or
migration work. The user authorizes one commit per fix on main. The P2 and P3
audit findings are out of scope. Preserve concurrent work in the shared checkout.
