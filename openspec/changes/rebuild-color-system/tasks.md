# Tasks

## 0. Preconditions

- [ ] 0.1 Confirm that the staged `complete-plan-workflows` edits to `root-screens.html`, `index.html`, and the tests are committed. Then confirm `git status` and the branch before any edit.
- [ ] 0.2 Update `add-app-navigation-shell` (design and tasks 17.2, 17.3, 18.4, 18.13) to use the Slate shell tint values from the token source instead of Harbor. Record the coordination in both changes.

## 1. Token source and generator (TDD)

- [ ] 1.1 Write `tools/tests/test_color_tokens.py` for the `tools/color_tokens.py` CLI and observe red. Cover these cases:
  - recipe derivation
  - a text pair below 4.5:1 fails and names the token, context, and ratio
  - a category pair below 0.05 simulated CVD distance fails
  - the hue rule passes achromatic colors
  - check mode exits 1 on a drifted marked region
  - write mode writes CSS, JavaScript arrays, and colorsets
  - invalid input exits 2
- [ ] 1.2 Implement `tools/color_tokens.py` from `candidate-generator.py` with the smallest code that passes 1.1. Observe green.
- [ ] 1.3 Create `docs/design/color-tokens.json` with the D2–D5 recipe. Run the generator and record 0 gate failures and the CVD minimums in `evidence.md`.

## 2. Contrast gate (TDD)

- [ ] 2.1 Extend `tools/tests/test_token_matrix.py` and observe red. Cover these cases:
  - `--gate` exits 1 for a pair below its floor and 0 when all pairs pass
  - `@media (prefers-contrast: more)` blocks are read
  - achromatic colors are excluded from hue checks
  - the advisory mode keeps exit 0
  - missing input keeps exit 2
- [ ] 2.2 Implement the changes in `.agents/skills/ios-html-mockup/scripts/token-matrix.py` (the floors in D7) and observe green.
- [ ] 2.3 Add the gate for every mockup and the index, and the `tools/color_tokens.py` check, to `tools/check.sh`.

## 3. Index palette board (review surface)

- [ ] 3.1 Add the token markers to `docs/design/index.html` and generate its token CSS and the `PALETTES`, `TOKEN_HEX`, and `CAT_HEX` mirrors.
- [ ] 3.2 Rebuild `SPECIMENS.palettes()` and `SPECIMENS.tokens()`:
  - four palettes × light, dark, and IC (emulated `prefers-contrast: more`)
  - the category set with tiles, a share strip, and a CVD simulation view
  - status rows with their symbols
- [ ] 3.3 Update `test_design_index_palette.py`, `test_design_index.py`, `test_design_index_decisions.py`, `test_design_index_foundations.py`, and `test_design_index_motion.py` to read ids and values from the token source. Run `-p 'test_design_index*.py'`.

## 4. Owner visual review (decision gate)

- [ ] 4.1 Render the index palette board in a browser in light, dark, and IC, at normal and one larger text size. Put each palette next to the owner's four reference images. Save the screenshots to `.local-output/`.
- [ ] 4.2 The owner accepts or adjusts each palette's hue and chroma and the category values. Record any JSON overrides, regenerate, and pass the gates. Record the decision with its date in `evidence.md`. **Do not start task 5 or 7 before this is accepted.**

## 5. DESIGN.md rewrite

- [ ] 5.1 Rewrite §9 "Palette and appearance" from scratch:
  - the four layers and the role table
  - the palette family and its recipe
  - the value tables for palettes, status, and categories (the category set enters DESIGN.md)
  - the Increase Contrast values
  - the tint roles and the affordance rule (D9)
  - covers, stickers, and the Ink lead
  - the no-gradient rule, kept as is
  - Mark the decisions as owner decisions of the acceptance date.
- [ ] 5.2 Replace the §11 contrast decision of 2026-10-06 with the gate floors. Update the §1 decision rows (Palette, Color use, Theme) and the §2 identity lines.
- [ ] 5.3 Reconcile the color wording in §4, §5, §6, §8, §10, §12, §14, and §16 with the new roles. Remove every Harbor, Lagoon, Verdant, Twilight, Copper, `--tint-text`, and "dark tint" reference.
- [ ] 5.4 Add a test that compares the DESIGN.md value tables with `color-tokens.json`, and observe it pass.

## 6. Contracts, skills, and docs

- [ ] 6.1 Rewrite the palette, status, category, and chart token tables in `.agents/skills/ios-html-mockup/references/visual-system.md`. Update its SKILL.md (default palette, hash keys, token-matrix gate use).
- [ ] 6.2 Update the color rules in these files:
  - `ios-accessibility` (numeric floors, required IC values)
  - `ios-charts` and `references/chart-forms.md` (palette-tinted ink and neutral)
  - `ios-mockup-implementation` (token source mapping)
  - the `ios-app-icons` references (Harbor → Slate)
  - Run `python3 tools/verify-skills.py`.
- [ ] 6.3 Update `docs/design/README.md` (the `pal` values), `docs/design/AGENTS.md` (the token contract, the markers, and "edit the token source, then run the generator"), `docs/design/mockups/README.md`, and `docs/features/experience/f-080-appearance-options.md`.

## 7. Mockups (one artifact per task; edit by `rg -n` and bounded ranges)

Do each step for each artifact in this order: `root-screens`, `upcoming-calendar`, `widgets`, `card-use-cases`, `difference-card`.

- [ ] 7.1 Add the markers and generate the token CSS and `PALS`. Update `S.pal`, the hash read and write, and the review panel. In `root-screens`, update the Settings `stAppearance()` list as well.
- [ ] 7.2 Replace the app-layer literal colors that duplicate a token with that token:
  - `color-mix(var(--tint) 86%,#000)`
  - `--tint-text` and `--tint-lead`
  - `--deep`
  - hard-coded `#FFF` and `#1C1C1E` on identity glyphs
  - Keep merchant brand colors, shadows, and system-material emulation.
  - List what stays in the handoff.
- [ ] 7.3 Add the non-color affordance (D9) where interactive text relies on the tint alone.
- [ ] 7.4 Update the artifact's template tests to read from the token source. Run its module and the gate, and observe them pass.
- [ ] 7.5 Render the changed states in a browser: light, dark, and `prefers-contrast: more`; normal and one larger text size; and the Slate and Graphite palettes. Add a dated handoff section with the observed results and the unrun checks.

## 8. Native shell tint (required by the color parity test)

- [ ] 8.1 Change `ShellTintTests` to expect the generated Slate values and observe red.
- [ ] 8.2 Generate the `ShellTint` and `ShellTintInk` colorsets and observe green. Update the comments in `ShellTint.swift` and `SpaceMonogram.swift`, and the reference ratio in `ShellAddInkTests`. Update `test_color_asset_parity.py`.
- [ ] 8.3 Run `./tools/build.sh` and the focused shell UI lane from `docs/testing.md`.

## 9. Integration

- [ ] 9.1 Run `python3 tools/run-python-tests.py`, the token gate on all artifacts, `tools/color_tokens.py` check mode, and `./tools/check.sh`.
- [ ] 9.2 Run `./tools/openspec.sh validate rebuild-color-system --strict --no-interactive`. Finish `evidence.md` with the commands, the results, the CVD and contrast minimums, and the unrun checks. Review the full diff for stray literal colors (`rg` for the old hex values and palette ids returns nothing).

TDD applicability: tasks 1, 2, 5.4, and 8 change tool or native behavior and follow red then green. Tasks 3, 5, 6, and 7 change design contracts and mockups; for these, production TDD is not applicable, and they are checked by the template tests, the token gate, and browser renders.
