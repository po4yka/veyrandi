# Design

## Context

The audit section "DESIGN.md" lists DM-01 to DM-27. The brief adds owner decisions 1 to 5 of 2026-10-14. Three tests read DESIGN.md: `test_design_md_colors.py` (the section 9 tables and the removed-name check), `test_design_index_motion.py` (the section 10 interaction table, 14 rows between the section 10 heading and the Icon motion heading), and `test_skill_integrity.py` (the file name only). Other tools cite section numbers, so no section is renumbered.

## Decisions

- Owner decisions are written in the owning section as "**Owner decision (2026-10-14):**" text. Earlier dated decisions stay, with the replaced part marked as replaced.
- The percent rule lives once, in section 4. Section 5 refers to it.
- "≈" and the word Estimate are defined once, in the number display rules of section 2.
- The hidden-mode table of section 12 is the one source for the outcome of each component. Other sections keep only a name or a local detail that agrees with it.
- The section 9 hex tables stay in DESIGN.md because `test_design_md_colors.py` compares them with `docs/design/color-tokens.json`. The section 10 interaction table stays for `test_design_index_motion.py`.
- The dated changelog of section 1 moves to `docs/design/decision-log.md`, and the long 2026-10-11 subscription chart recipes move to `docs/design/chart-recipes.md`. Each moved decision keeps its date, and DESIGN.md keeps a one-sentence summary with a link.
- Wording fixes need no TDD: no production behavior changes. The tests that read DESIGN.md are the check.

## Non-goals

No mockup, skill, Swift, or token change. No new owner decision beyond the five of 2026-10-14. Design defaults added here (for example the hero shrink floor) are marked **Design default** so that the owner can change them.
