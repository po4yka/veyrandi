# Tasks

## 0. Preconditions and in-flight changes

- [x] 0.1 Confirm the branch and `git status`. The staged `complete-plan-workflows` mockup edits landed in `740f4d92`; rebase this work on the current `main`.
- [x] 0.2 Archive `simplify-change-acceptance` (0 open tasks) before this change with `./tools/openspec.sh archive simplify-change-acceptance --skip-specs --yes`. Its delta ADDs "Scoped accessibility review" and "Advisory contrast reports", which are already in the main spec, so a normal archive would reject the duplicates. Confirm that `openspec/specs/test-validation/spec.md` holds both requirements before this change's delta is applied.
- [x] 0.3 Rewrite the Harbor text in the in-flight changes to name the token source instead of hex values:
  - `add-app-navigation-shell`: `specs/app-shell/spec.md` "Tint and glass" (lines 518-536), `design.md`, and open tasks 17.2, 17.3, 18.4, and 18.13
  - `adopt-waterlemon-icon-workflow`: `specs/development-workflow/spec.md` (lines 8-17)
  - Validate both changes strictly.

## 1. Token source and tool (TDD)

- [x] 1.1 Write `tools/tests/test_color_tokens.py` for the `tools/color_tokens.py` CLI and observe red. Cover these cases:
  - `--write --target <file>` replaces only the marked region
  - `--target colorsets` writes light, dark, and high-contrast appearances
  - `--check` exits 1 and names the file and token for a drifted region, and exits 0 when clean
  - `--gate` exits 1 and names the pair for a text pair below 4.5:1 on a surface or a fill, a graphic pair below 3:1, an IC value with less contrast than its normal value, `--c-uncat` below 3:1 on a track, two category hues closer than 25 degrees in any mode, a category pair below the 0.035 color-blindness distance, and a category within 0.07 of a status color
  - `--gate` exits 0 on the stored values
  - missing or malformed input exits 2
- [x] 1.2 Implement `tools/color_tokens.py` with the smallest code that passes 1.1. Reuse the color math and the pair list of `candidate-generator.py`; the tool reads values and does not derive them. Observe green.
- [x] 1.3 Create `docs/design/color-tokens.json` from `candidate-generator.py --json`: values, palette ids, the default, and the D7 floor table. Run `--gate` and record the result, the CVD minimum, and the separation minimums in `evidence.md`. Do not write any target yet.

## 2. Contrast gate in token-matrix (TDD)

- [x] 2.1 Extend `tools/tests/test_token_matrix.py` and observe red. Cover these cases:
  - `.spec` and `.stage` selectors are accepted
  - rules inside `@media (prefers-contrast: more)` and `.spec.ic` and `.stage.ic` rules are read into IC columns
  - floors are read from the token source
  - `--gate` exits 1 on a floor or separation finding and exits 0 when clean
  - unused-token findings stay warnings
  - the advisory mode keeps exit 0
  - missing input keeps exit 2
  - Update the pinned output strings at lines 43-57 and 69 to the new check list.
- [x] 2.2 Implement the D7 changes in `.agents/skills/ios-html-mockup/scripts/token-matrix.py`:
  - selector support
  - at-rule recursion
  - IC columns
  - the new check list; remove `--tint-text`, `--tint-lead`, and `--cv-ink`, and add `--cv-deep`, `#2C2C2E`, and the Ink lead
  - ΔE rules in place of the hue rule
  - Observe green. Do not add it to `tools/check.sh` yet.

## 3. Owner review board (scratch output; the committed index is not changed yet)

- [x] 3.1 Copy `docs/design/index.html` to `.local-output/color-review/index.html`, add the markers to the copy, and run `--write --target .local-output/color-review/index.html`. Rebuild `SPECIMENS.palettes()` and `SPECIMENS.tokens()` in the copy:
  - four palettes in light, dark, and IC (`.spec.ic` blocks)
  - the category set with tiles, a share strip on a track, and a color-blindness simulation view
  - the accepted neighbors from D5, side by side
  - status rows with their symbols
  - The committed index, the tests, and the colorsets stay on Harbor, so `main` stays green until task 4.2.

## 4. Owner visual review (decision gate for tasks 5-9)

- [x] 4.1 Render the scratch board in a browser with emulated `prefers-contrast: more` at normal and one larger text size, in light and dark, next to the four images in `.local-output/color-references/`. Check:
  - the low-chroma tint affordance and Graphite
  - the blue and purple category pairs
  - the accepted neighbors (Housing and negative, Fees and positive, Transport and Travel with Slate)
  - Save screenshots to `.local-output/`.
- [x] 4.2 The owner accepts or edits values in `color-tokens.json`. Pass `--gate`. The owner confirms the proposed thresholds (the 0.035 color-blindness floor and the IC graphics floor). Record the dated decisions in `evidence.md`. **Do not start tasks 5-9 before this is accepted.**

## 5. Design index and native shell tint together (after 4.2; keeps the parity test green)

- [x] 5.1 Write the failing tests first and observe red:
  - `test_design_index.py`: `pal=bogus` and `pal=harbor` select Slate; the default hash has `pal=slate`; round-trip `pal=stone`
  - `test_design_index_palette.py`: ids and values are read from `color-tokens.json`
  - `test_color_asset_parity.py`: nesting-aware parsing (base values outside at-rules; IC values from media and `.ic` rules); `SOURCES` maps the colorsets to the Slate tokens, including the high-contrast appearances
  - `ShellTintTests`: the Slate values for light, dark, and high-contrast appearances
- [x] 5.2 Add the markers to `docs/design/index.html` and run `--write --target docs/design/index.html` and `--write --target colorsets` in the same step. Move the rebuilt specimens from the scratch board. Update these places:
  - the `REVIEW.pal` options
  - the A/B wall frames (lines 1929-1931)
  - the registry and decision entries at lines 588, 625, 795 (the no-numeric-gate decision), 1004 (the Harbor palette), 1072, and 1078
  - the comments in `ShellTint.swift` and `SpaceMonogram.swift`
  - the reference ratio in `ShellAddInkTests`
- [x] 5.3 Update `test_design_index_decisions.py`, `test_design_index_foundations.py`, `test_design_index_motion.py`, `test_design_index_charts.py` (lines 183 and 203), and `test_design_index_screens.py` to read from the token source. Run `-p 'test_design_index*.py'`, `test_color_asset_parity.py`, the gate on the index, and the Swift shell tests. Observe green.
- [x] 5.4 Run `./tools/build.sh` and the focused shell UI lane from `docs/testing.md`. In the dark appearance and in IC, inspect the system-drawn tinted controls: the Add action, toggles, sidebar selection, and the monogram. Set `ShellTintInk` explicitly where the contrast is below 4.5:1. If a system control cannot take an explicit on-tint color, record it as an open defect with its measured ratio in `evidence.md`; this does not close the task.

- [x] 5.5 Native palette selection (added by `main` while this change was in progress) follows the token source. Write a failing `ShellTintTests` case first: `NativePalette.allCases` and the default equal the token source palette ids and default, and every palette has generated tint and ink sets with four appearances. Then change `NativePalette` to `slate`, `sage`, `stone`, and `graphite` (default `slate`). Generate one tint and ink set pair per palette with `tools/color_tokens.py --write --target colorsets`, which removes the old palette sets. Update the persistence, session, and lock tests. Under the pre-release policy, a stored old palette id is not migrated.

## 6. DESIGN.md

- [x] 6.1 Write the DESIGN.md parity test and observe red: the §9 value tables (palettes, status, categories, system label alphas) are compared with `color-tokens.json`.
- [x] 6.2 Rewrite §9 "Palette and appearance" from scratch, marked as owner decisions of the acceptance date:
  - the four layers and the role table
  - the system label alphas and the tertiary-label rule
  - the palette, status, and category tables, so that the category set is in DESIGN.md
  - IC values
  - the on-tint rule and the Ink-lead overrides
  - covers with text only on deep
  - the tint roles and the non-color cues (D9)
  - the no-gradient rule, kept as is
  - Observe 6.1 green.
- [x] 6.3 Replace the §11 contrast decision of 2026-10-06 with the floors. Update these places:
  - §1 decision rows (Palette, Color use, Theme)
  - §2 identity lines (175-186)
  - §5 line 690 ("no numeric contrast minimum" for rings)
  - §7 line 859 (story cover)
- [x] 6.4 Reconcile the color wording in §4, §5, §6, §8, §10, §12, §14, and §16 with the new roles. Remove each Harbor, Lagoon, Verdant, Twilight, Copper, `--tint-text`, `--tint-lead`, and "dark tint" reference.

## 7. Contracts, skills, and docs (after 4.2)

- [x] 7.1 `.agents/skills/ios-html-mockup/references/visual-system.md`:
  - rewrite the palette, status, category, and chart token tables
  - correct the separator and fill values (D2)
  - Update its SKILL.md (default palette, hash keys, the token source, and the gate).
- [x] 7.2 Update the color rules in these places:
  - `ios-accessibility` (floors, required IC values, the tertiary-label rule)
  - `ios-charts` and `references/chart-forms.md` (palette ink and neutral, the current-period cue)
  - `ios-mockup-implementation` (token source mapping)
  - the `ios-app-icons` references (Harbor to Slate in `generation.md` lines 11 and 89, and `art-direction.md` line 59)
  - Run `python3 tools/verify-skills.py`.
- [x] 7.3 Update the docs:
  - `docs/design/README.md` (the `pal` values)
  - `docs/design/AGENTS.md` (the token contract and markers, and "edit `color-tokens.json`, then run the tool")
  - `docs/design/mockups/README.md`
  - `docs/features/experience/f-080-appearance-options.md`
  - `docs/color-palette-research.md`: add a dated note in "Relevance to Veyrandi DESIGN.md" that this change resolves its findings

## 8. Mockups (after 4.2; one artifact per task; `rg -n` and bounded ranges only)

Do each step for each artifact in this order:

| Artifact | Template tests |
| --- | --- |
| `root-screens` | signature, settings, annotations, state, security, audit_p2, capital, p1, records, tiles, taste_planning, plus `test_mockup_design_audit_p1.py` and `test_mockup_design_audit_p2.py` |
| `upcoming-calendar` | `test_mockup_design_audit_p2_calendar.py`, `test_upcoming_mockup_subscriptions.py` |
| `widgets` | `test_mockup_design_audit_p2_widgets.py` |
| `card-use-cases` and `difference-card` | `test_mockup_design_audit_p2_catalogs.py` |

- [x] 8.1 Write the artifact's failing runtime tests first and observe red:
  - `pal=harbor` selects Slate and rewrites the address
  - the `PALS` ids
  - for `root-screens`: the Settings palette list with Slate as the default, and the Ink-lead tint
- [x] 8.2 Add the markers and run `--write --target <artifact>`. Update `S.pal`, the hash read and write, the review panel, and `stAppearance()` in `root-screens`. Observe 8.1 green.
- [x] 8.3 Replace the app-layer literal colors that duplicate a token:
  - `color-mix(var(--tint) 86%,#000)`
  - `--tint-text`, `--tint-lead`, `--deep`, and `--cv-ink`
  - `#FFF` and `#1C1C1E` on identity glyphs; use `--on-identity`
  - Keep merchant brand colors, shadows, glass emulation, and the widget tinted and clear looks. List the kept literals in the handoff.
- [x] 8.4 Add the D9 cues where interactive text or the current period relies on the tint alone. Add a runtime test for each cue.
- [x] 8.5 Update the artifact's other template tests to read from the token source. Run the artifact's modules and the gate, and observe green.
- [x] 8.6 Render the changed states in a browser:
  - light, dark, and emulated `prefers-contrast: more`
  - normal and one larger text size
  - Slate and Graphite
  - Reduce Transparency, where glass shows
  - Differentiate Without Color states
  - Record the results:
    - `root-screens`, `upcoming-calendar`, and `widgets`: rewrite the stale Harbor and token references in the handoff, and add a dated section.
    - `card-use-cases` and `difference-card`: update the notes panel, which is their handoff.

## 9. Integration

- [x] 9.1 Add `tools/color_tokens.py --check --gate` and `token-matrix.py --gate` for each mockup and the index to `tools/check.sh`.
- [x] 9.2 Run `python3 tools/run-python-tests.py`, `./tools/check.sh`, and `./tools/openspec.sh validate rebuild-color-system --strict --no-interactive`.
- [x] 9.3 Run the stale-reference sweep and confirm that it prints nothing:
  - Pattern: `rg -n -i 'harbor|lagoon|verdant|twilight|copper|#1F6F7F|#4FB0BF|#062A30|--tint-text|--tint-lead|--cv-ink' DESIGN.md docs/design .agents/skills tools Sources Tests UITests docs/features`
  - Exclude `docs/color-palette-research.md`, `openspec/changes/archive/`, this change, and `tools/tests/test_icon_export.py` (an arbitrary input hex).
  - In `root-screens.html`, the recovery-kit word "harbor" is excluded by line.
- [x] 9.4 Finish `evidence.md` with the commands, the results, the contrast and CVD minimums, the native audit, and the unrun checks.

TDD applicability: tasks 1, 2, 5.1-5.2, 6.1, 8.1, and 8.4 change tool, mockup runtime, or native behavior; each observes red, then green. Tasks 3, 6.2-6.4, 7, and 8.3 change design contracts, scratch review output, and static styling. These are checked by the template tests, the gate, and browser renders, and production TDD is not applicable to them.

## 10. Follow-up owner decisions (2026-10-14, design.md D11)

- [ ] 10.1 DESIGN.md: record D11.1 (price change: ink mark, arrow symbol, new price as text) in §5, D11.2 (standalone text actions) and D11.3 (Ink-lead toolbar Add) in §9 "Non-color cues" and "The Ink lead", and D11.4 (palette names stay in English). Update the ios-charts, ios-html-mockup, and ios-accessibility guidance. Run `test_design_md_colors.py` and `python3 tools/verify-skills.py`.
- [ ] 10.2 Mockups, red then green per artifact:
  - First write the failing runtime tests: the charge-stream price change draws no `var(--tint)` and has an arrow symbol and the new price text; every standalone text action has `.act-shape`; on the Ink lead the toolbar Add has the dark tint.
  - Then implement in `root-screens` and `upcoming-calendar` (charge stream) and in every artifact with standalone text actions. Add the Add selector to the ink-lead marker templates.
  - Gate each file to 0 failures, pass `--check`, render light and dark with Slate and Graphite, and add a dated handoff entry.
- [ ] 10.3 Native: add `ActionCapsuleButtonStyle` (neutral secondary-system-fill capsule, tint label). Apply it to every standalone text action in VeyrandiUI forms and sheets under D11.2, and list each one in evidence.
  - TDD does not apply to this static styling. Instead: run `./tools/build.sh` and the unit lane. Inspect Settings, the setup flow, and one planning form on the Simulator in dark appearance with IC, in Slate and Graphite. Measure the label contrast on the capsule from a screenshot: 4.5:1 or more, and 7:1 or more in IC.
- [ ] 10.4 Integration: run the full Python suite, the color gates, strict validation, and the sweep. Merge into `main`.

