# Evidence

## 0. Preconditions and in-flight changes

- 0.1: on `main` (ahead of `origin/main` by the plan commit `f7421108`). The staged `complete-plan-workflows` work is in `740f4d92`. Unrelated working-tree edits from another session (`docs/design/mockups/root-screens.html`, `complete-purchase-decision-workflows/`) were left untouched.
- 0.2: every requirement of the `simplify-change-acceptance` deltas (development-workflow: 3, test-validation: 3) was compared with `openspec/specs/` and found identical. `./tools/openspec.sh archive simplify-change-acceptance --skip-specs --yes` archived it as `2026-10-13-simplify-change-acceptance`. `openspec/specs/test-validation/spec.md` still holds "Scoped accessibility review" and "Advisory contrast reports".
- 0.3: the Harbor contract text now names the color token source in `add-app-navigation-shell` (spec "Tint and glass", design lines 18, 320, 322, and 496, and tasks 17.2, 17.3, 18.4, and 18.13) and in `adopt-waterlemon-icon-workflow` (development-workflow spec). Historical lines that record the Lagoon-to-Harbor move stay as history. `./tools/openspec.sh validate <change> --strict --no-interactive` is valid for both changes and for this change.

## 1. Token source and tool

- `docs/design/color-tokens.json` was written from `candidate-generator.py --json` (stored values, palette ids and names, the default palette, system label alphas, fills, track and tile values, surfaces, and the floor table). It was written before the tests because the tests use it as their fixture.
- 1.1 red: `tools/color_tokens.py` was a stub that parsed the flags and did nothing. `python3 -m unittest discover -s tools/tests -p 'test_color_tokens.py'` ran 17 tests: 14 failures (exit codes 0 instead of 1 or 2, missing generated rules, unchanged marked regions) and 2 errors (no color set files written). The stored-values gate test passed trivially.
- 1.2 green: after the implementation, the same command ran 17 tests, OK. Two defects were found and fixed on the way to green: the fill composite had its arguments in the wrong order, and the drift parser lost the `@media` context, so IC rules hid light-mode drift.
- 1.3: `python3 tools/color_tokens.py --gate` exits 0. The measured minimums are:
  - category color-blindness distance 0.0377 (Subscriptions and Health, dark; floor 0.035)
  - category to status 0.072 (Housing and `--neg`, IC light; floor 0.07)
  - category to chromatic tint 0.044 (Transport and Slate, dark; floor 0.04)
  - category hue gap 25.0 degrees (Groceries and Transport, dark; floor 25; no margin)
- No target has markers yet. The tool is not in `tools/check.sh` (task 9.1).

## 2. Contrast gate in token-matrix

- 2.1 red: `tools/tests/test_token_matrix.py` was rewritten for the new contract:
  - `--tokens` floors
  - `--gate` exit 1 and exit 0
  - IC columns from `@media (prefers-contrast: more)` and from `.spec.ic`/`.stage.ic`
  - IC lower than normal
  - `.spec` and `.stage` selectors
  - ΔE separation, hue gap, and color-blindness rules
  - achromatic exclusion
  - unused tokens stay warnings
  - a missing token source exits 2
  - Against the unchanged script, `python3 -m unittest discover -s tools/tests -p 'test_token_matrix.py'` ran 15 tests: 14 failures. Two tests passed trivially: the missing input, and the achromatic case, which asserts only the absence of a finding.
- 2.2 green: after the change, the same command ran 15 tests, OK. Two defects were fixed on the way to green:
  - The table printed "all palettes" instead of "all".
  - Rules inside the IC media block got one extra specificity point and beat `.app.dark` in the dark IC column. A media query adds no specificity in a browser; only the `.ic` class adds one.
- The reporter reads all six artifacts in advisory mode (exit 0). The index exited 2 before this change. Each artifact shows about 130 warnings on the current Harbor-era tokens, for example `--label2` at 3.44:1.
- `test_mockup_design_audit_p2.FeesOliveTests.test_token_matrix_reports_no_fees_hue_warning` asserted no `--c-fees vs` line. The hue rule it relied on is replaced. The assertion now checks the successor rule (`separation --c-fees vs`, status and tint separation), which holds on the current tokens. It is renamed `test_token_matrix_reports_no_fees_separation_warning`. The new rules also report color-blindness and hue-gap findings for Eating out and Fees in the old category set (0.022 under protanopia, a 23-degree gap). They are recorded here as known defects of that set, which task 8 replaces. Result: `FeesOliveTests` ran 2 tests, OK.
- The reporter is not added to `tools/check.sh` yet (task 9.1).

## 3. Owner review board

- 3.1: the board is `.local-output/color-review/index.html`, an ignored scratch copy of the index. A scratch build script made the copy:
  - The `.spec`/`.stage` token CSS is replaced with a `color-tokens` marker, scope `.spec,.stage,.pv` with `ic-class`. `.pv` is a fixed-mode panel that `renderSpecimens()` does not reset.
  - The lead tokens alias the system tokens.
  - `PALETTES`, `CAT_HEX`, and the default `pal` derive from the generated `COLOR_TOKENS`. `TOKEN_HEX` is removed.
  - `SPECIMENS.palettes()` and `SPECIMENS.tokens()` are rebuilt:
    - four palettes × light, dark, IC light, and IC dark
    - system text, fill chip, and status rows with their symbols
    - category tiles, bars on tracks, and a share strip
    - a Machado 2009 color-blindness view in light and dark
    - the accepted neighbors with hue gap and ΔE computed in the page
- Checks on the board:
  - `python3 tools/color_tokens.py --write --target .local-output/color-review/index.html`, then `--check` on the same target: exit 0.
  - `token-matrix.py .local-output/color-review/index.html --gate --fail-only`: `Gate: 0 failure(s), 0 warning(s)`.
- Browser (built-in browser, served by a local `color-review` launch entry on port 8797):
  - A fresh tab has no console messages.
  - 4 palette rows, 22 panels, 8 color-blindness rows, and 4 neighbor groups render.
  - Computed tokens match the source: Slate IC dark `--tint` `#C2E2FF` and `--on-tint` `#030E19`, Slate dark `#92B6D5`, Sage light `#3C635E`.
  - The neighbor figures computed in the page (Housing and negative 10.3/10.0 degrees, Fees and positive 9.9/10.3, Transport and Slate 20.4/19.4, Travel and Slate 9.9/10.5) match the Python gate.
  - The address follows `mode` and `pal`, and the default is `pal=slate`.
- Two render defects were found in screenshots and fixed:
  - The chevron wrapped below the link, because a panel `svg` rule also matched symbol outlines.
  - The cover artwork inherited the index `.art` border.
- The committed index, its tests, and the color sets are unchanged, as task 3 requires. A first board load had a stray `};` from a cut. It was fixed, and the script parses.

## Checks after tasks 0-3

- `python3 tools/run-python-tests.py`: 2059 tests, 8 failed workers.
  - Three `test_skill_integrity` failures came from this work: the `ios-html-mockup` lock still had the old `token-matrix.py` hash. Only that file differed. Its hash and the tree hash in `skills-lock.json` were updated. Result: `python3 tools/verify-skills.py` verified 44 skills, and `test_skill_integrity` is OK.
  - Two headless Chrome timeouts happened under the parallel load: `test_mockup_design_audit_p1.UnacceptedSentenceChipTests` and `test_mockup_design_audit_p2.UpcomingGridCaseAndSelectionTests`.
  - Four `root-screens` behavior tests failed against the working tree: `test_root_mockup_p1` hygiene, plan menu, and subscription chooser, and `test_root_mockup_settings` notification states. Another session is editing `root-screens.html` and its tests in that working tree.
- Isolation check: a temporary worktree at `HEAD` with only this change's files copied in.
  - The four `root-screens` tests: 20 tests, OK.
  - `test_color_tokens`, `test_token_matrix`, `test_skill_integrity`, `FeesOliveTests`, and the two Chrome tests: 47 tests, OK.
  - `test_design_index*.py`: OK.
  - `test_color_asset_parity.py`: OK.
  - The worktree was removed.

## 4. Owner visual review

- 4.1: the board was served at `http://localhost:8797/` (`.local-output/color-review/index.html`) in the built-in browser. Screenshots of the palette rows and the color-blindness view were inspected (section 3). The owner reviewed the board with the reference images in `.local-output/color-references/`.
- 4.2 owner decision (2026-10-13): "I accept the palette". The values in `docs/design/color-tokens.json` are accepted with no edits. The board showed the floors that this acceptance covers: the 0.035 category color-blindness floor, and the IC graphics floor of 3:1 with "IC never lower than normal". `python3 tools/color_tokens.py --gate` exits 0 on the accepted values.

## Tool extension for the mockups (before task 8)

- Red: `test_color_tokens.WriteAndCheckTests.test_ink_lead_selectors_take_the_dark_values` failed: the `ink-lead` marker option wrote no lead rules.
- Green: `python3 -m unittest discover -s tools/tests -p 'test_color_tokens.py'` ran 18 tests, OK. The `ink-lead="TEMPLATE|..."` option writes the dark values for the Ink lead (without `--bg`), and the IC dark values in the media block. `{pal}` is replaced by `[data-pal=ID]`. This covers `.app.ink:not(.dark) .lead` and the catalogs' `.lead.cs-inkcard`.
