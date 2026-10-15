# Design

## Context

Follow-ups of `fix-design-audit-r2-system` and `fix-design-audit-r2-flows-spaces`, on branch `integrate/design-audit-2`. The mockup is an offline HTML artifact, so production TDD is not applicable. Template tests (Node VM) and Chrome geometry checks are the red-green evidence.

## Decisions

- AX overflow: reuse the rule of `fitHeroes()` (shrink as one unit to 0.7, never below). A figure that stays too wide at 0.7 goes to its own line. Text wraps between words. The geometry check asserts `scrollWidth <= clientWidth` for the scroll area at AX3 and AX5.
- Period chevrons keep a 44 pt target at every size.
- Sheet title: same rule as the large title (wrap between words, one over-wide word shrinks to 0.7).
- Forms: `lfFields` always uses `r2fFields`. Optional ids are declared per field list. Pre-release policy: no fallback to the old builder.
- Names: the new names replace the old ones everywhere they name these screens.
