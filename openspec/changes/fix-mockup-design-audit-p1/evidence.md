# Evidence

Per-fix red/green records are in `evidence/f01.md` through `evidence/f07.md`.
All checks use the synthetic offline artifacts. No Swift, Xcode graph, or package
manifest changed. Native TDD, Simulator rendering, VoiceOver, and device checks
are outside this change.

## Commits on main

| Fix | Commit | Subject |
| --- | --- | --- |
| F01 | `1b8dc2fb` | show one space until spaces persist |
| F02 | `a7515f3b` | drop Harbor middle and pale cover colors |
| F03 | `d01cbbc4` | open the AI change preview as a large sheet |
| F04 | `bd39ad42` | use the dark mark ink on sentence sticker glyphs |
| F05 | `6fa09437` | tag unaccepted sentence chips in the card catalog |
| F06 | `d9709b79` | keep empty income markers empty in tinted widgets |
| F07 | `dbf3b856` | draw Control Center glyphs in white |
| Review | `f837c4f8` | close review gaps in the AI preview and space gate |
| Review | `e7387e82` | remove leftover Harbor cover proposal text |

The first F02 commit (`8ab9bc84`) also took files that another session had staged
in the shared index. It was local and unpushed. It was replaced at once with
`git reset --soft HEAD~1` and an explicit-path commit (`a7515f3b`); the other
session's staged files returned to the index unchanged. Later commits use
explicit pathspecs.

## Independent review

A read-only code review of the seven fix commits found no high-severity defects.
It found four medium gaps and several low ones. Fixed in `f837c4f8` and
`e7387e82`, each with a regression observed red first:

- A conflict found at Apply was dropped silently. Apply now refreshes the preview
  with the reason, writes nothing, and a second Apply saves the rest.
- The result sentence counted the whole package; it now counts saved rows only.
- When every write failed, the banner said "0 changes applied"; it now says
  "Nothing was saved. The records keep their categories."
- Closing the space gate left an open New space sheet; it now clears all
  transient state.
- Apply is disabled at zero changes. Escape runs the named sheet dismiss.
- Two index entries still called the Harbor middle and pale colors proposals.
- The Control Center glyph inherits the control color instead of a literal.

Not changed, with reasons:

- The Sync conflict review state names Home in the one-space default. A conflict
  with another person needs a shared space; renaming it to Personal made the
  fixture incoherent and broke its settings test. Recorded as a known limit in
  the root handoff.
- The `.tag.no` review tag uses a literal near-black, like the existing Proposal
  tag (`#6C6C70`); `--review` marks Open boards.
- 17 boards carry both Open and Not accepted; Open tracks other owner questions.
- Chips outside a sentence (settle up, filters, agenda, entry context) are out of
  the §9 sentence-chip rule.

## Browser review

Chrome DevTools on `file:` URLs, 2026-10-12. Screenshots are in the ignored
`.local-output/audit-p1-fixes/` folder; the per-fix files name them.

| Area | Observed result |
| --- | --- |
| Space menu | Default: Personal with a checkmark and Settings. Persisted spaces writes `spaces=persisted`; One space removes it. |
| Harbor cover | Deep teal `#1F6F7F`, white text and artwork, light EN L and dark RU xxL; no clipping. |
| AI preview | Large sheet, 878 pt of 956; pinned footer. RU xxL: Cancel and Apply side by side, 184 pt each; result shows Сохранено, locked toggle, Готово. |
| Sticker glyph | Dark Housing tile with a near-black glyph. |
| Card catalog | 31 boards tagged Not accepted; no "default" on rejected forms. |
| Tinted widget | Income dots over weeks 1 and 3 only. |
| Control Center | White plus on the light-appearance platter. |

No console errors or warnings on the inspected pages. The review-follow-up
states (refresh after a conflict, Nothing was saved, disabled Apply) are covered
by runtime tests and were not inspected in a browser.

## Integrated checks

- `./tools/openspec.sh validate fix-mockup-design-audit-p1 --strict`: valid.
- `python3 tools/run-python-tests.py` after the review follow-up: 1,777 tests
  passed in 112 workers, 0 failed.
- `build-gate -- mise exec -- ./tools/check.sh` in a detached worktree
  (`.local-output/wt-audit-p1`) at `dbf3b856`: passed (exit 0). 1,772 Python tests
  passed; workflow, security, spec, skill, Swift lint, package compilation, and
  package tests passed; production line coverage 93.13% (21,178/22,740), above
  the 93.08% floor. An earlier run failed once on
  `SoftContinuityMotionTests.test_the_leaving_sheet_and_menu_copies_hold_their_end_value_until_removed`
  (Chrome probe returned no output under 111 parallel workers); the test passed
  three times alone and in the clean rerun.
- Final `build-gate -- mise exec -- ./tools/check.sh` at `e7387e82` in the same
  worktree: passed (exit 0). 1,777 Python tests passed in 112 workers, 0 failed;
  production line coverage 93.13% (21,178/22,740).
- `git diff --check`: passed for each commit.

Unrun: native Simulator, VoiceOver, Increase Contrast, iPad form sheets for the
AI preview, and native WidgetKit and Control Center rendering.
