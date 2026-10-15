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

## 6. DESIGN.md (worker, reviewed by the parent)

- 6.1 red: `python3 -m unittest discover -s tools/tests -p 'test_design_md_colors.py'` failed 8 of 8 against the old DESIGN.md. Seven tests found no §9 table with the required header, and the removed-terms test failed on line 94 and other lines.
- 6.2 to 6.4: §9 "Palette and appearance" is rewritten as owner decisions of 2026-10-13: layers, roles, system label alphas, palettes, on-tint rule, covers, Ink lead, status, categories with the D5 gates, accepted neighbors, neutral first, non-color cues, floors and gate, and the no-gradient rule kept. §1, §2, §5, §7, §9 hierarchy, §11, and §16 are reconciled.
- Green: the same command ran 8 tests, OK. `rg -n -i 'harbor|lagoon|verdant|twilight|copper|--tint-text|--tint-lead|dark tint|no mandatory numeric' DESIGN.md` prints nothing. `git diff --check` is clean. `test_design_index_motion.py` (it reads DESIGN.md) is OK.
- Open for the owner: §5 (owner decision 2026-10-11) puts a tint mark at a price change in the subscription charge stream. That is a chart mark in the tint, which the D9 role list does not allow. It stays unchanged because it is an owner decision.

## 7. Contracts, skills, and docs (worker, reviewed by the parent)

- Rewritten from the token source:
  - `visual-system.md` (color tables, separator .29 and fill .16, floors and gate, accepted neighbors) and the ios-html-mockup SKILL.md
  - ios-accessibility (floors, required IC values, tertiary-label rule)
  - ios-charts and chart-forms.md (palette ink, neutral, and track; the current-period cue)
  - ios-mockup-implementation (JSON-to-asset mapping)
  - the ios-app-icons references (Slate)
  - `docs/design/README.md`, `docs/design/AGENTS.md`, `docs/design/mockups/README.md`, and f-080
  - a dated note in `docs/color-palette-research.md`
- `skills-lock.json` is updated for five skills by targeted hash replacement.
- Checks: `python3 tools/verify-skills.py` verified 44 skills. `test_skill_integrity.py` ran 10 tests, OK. The stale-name sweep over the changed skill and doc files prints only history lines in `docs/color-palette-research.md`, which task 9.3 excludes.

## 8. Mockups (three workers, reviewed by the parent)

- root-screens:
  - Red, 8.1: `cd tools/tests && python3 -m unittest test_root_mockup_colors` failed. PALS, the review panel, and Settings listed harbor, lagoon, verdant, twilight, and copper. The fallback raised a runtime error. The Ink-lead tint was `#1F6F7F`.
  - Red, D9 (`NonColorCueTests`), against the original page: the net-worth stroke used `--tint-lead`, the link had no underline, and the trend strokes were equal (2.5 and 2.5).
  - Green: all 39 owned and shared modules passed (1,625 tests). One Chrome timeout under parallel load passed on rerun.
  - `token-matrix.py --gate`: 0 failures, 0 warnings.
- upcoming-calendar and widgets:
  - Red: calendar 6 tests with 14 failures, widgets 6 tests with 12 failures (token source, tint, StandBy values, link underline, trend cue).
  - Green:
    - `test_mockup_design_audit_p2_calendar`: 15 tests, OK.
    - `test_upcoming_*`: 27 tests, OK.
    - `test_mockup_design_audit_p2_widgets`: 14 tests, OK.
    - `test_widget_mockup_*`: 9 tests, OK.
  - Gate: 0 failures.
  - Parent rerun: drift and gate are clean, and the modules pass. One calendar error came from the root worker's shared `token_block` helper. The helper was fixed to fall back to the whole stylesheet, and the test passes.
- card-use-cases and difference-card:
  - Red: 27 failures in 18 tests.
  - Green: `test_mockup_design_audit_p2_catalogs` ran 19 tests, OK. The parent reran it after the `ink-lead-keep` change: 19 tests, OK.
  - Gate: 0 failures.
  - The D9 test passed on its first run, because no tint-only text exists in the catalogs (all tint text is in a button shape). It was not observed red.
- Tool changes made by the parent during task 8, each red then green in `test_color_tokens.py` (19 tests, OK):
  - the `ink-lead` option
  - the `ink-lead-keep` option, which replaces the catalogs' hand list of 29 inherited token names (same names, generated)
- Render checks (workers, headless Chrome, inspected PNGs):
  - Slate and Graphite in light and dark, xxL, and the Ink lead.
  - IC: DevTools `Emulation.setEmulatedMedia` for root-screens; a scratch copy with the media query forced on for the other pages.
  - Reduce Transparency glass in root-screens and the catalogs.
  - Not done: Differentiate Without Color as a separate state, Safari or Firefox, VoiceOver, and native rendering.
- Open findings:
  - On the Ink lead (a proposal), the toolbar Add button sits outside `.lead` and keeps the light tint: about 2.9:1 against `#131315`, and 1.7:1 in IC.
  - Borderless text buttons in sheet action rows (Cancel, Retake) keep the native style, so the tint is their only cue. D9 asks for a non-color cue; native Button Shapes covers this on device.
  - DESIGN.md §5 (owner decision 2026-10-11) keeps a tint mark at a price change in the subscription charge stream, which D9 does not list.
  - Palette names stay English in Russian Settings.
- 9.1: `tools/check.sh` runs `python3 tools/color_tokens.py --check --gate` and `token-matrix.py --gate --fail-only` for the index and the five mockups. A dry run of these lines passed.

## 5. Design index and native shell tint

- 5.1 red:
  - `test_design_index_palette.py` was rewritten for the generated board: 8 of 11 failed (no markers, old PALETTES, old board markup). The 3 spacing and record tests passed.
  - `test_design_index.py` was updated: an unknown or removed `pal` selects Slate and rewrites the address, the shared state uses `stone`, and the decision is named "Slate palette".
  - `test_color_asset_parity.py` was rewritten to compare the color sets with the token source through `tools/color_tokens.py --check --target colorsets`, and to require four appearances. This is simpler than the planned nesting-aware CSS parse, with the same guarantee, because the index itself is checked against the source. 3 of 3 failed.
  - `ShellTintTests` now reads its expected values from `docs/design/color-tokens.json` for light, dark, high-contrast light, and high-contrast dark. `swift test --filter ShellTintTests` failed on `entries.count == 4` and on the missing high-contrast entries.
- 5.2: `docs/design/index.html` has the generated region (`scope=".spec,.stage,.pv" ic-class`) and `COLOR_TOKENS`, ported from the reviewed board by a scratch script:
  - PALETTES, CAT_HEX, and the default are derived. TOKEN_HEX and the old tile CSS are removed.
  - `.ctile` keeps only the lead surface.
  - `readHash` sends an unknown palette to the default.
  - The decisions, the evidence row, and the A/B palette frames are updated, and the hub "accepted" pill uses the Slate tint.
  - `--write --target colorsets` wrote `ShellTint` and `ShellTintInk` with four appearances.
  - Comments in `ShellTint.swift` and `SpaceMonogram.swift` are updated. `ShellAddInkTests` matches the dark on-tint `#0A1723` (it was the Harbor ink) and records white on the Slate light tint as 6.82:1.
- Green:
  - `test_design_index_palette`: 11 tests, OK.
  - `test_color_asset_parity`: 3 tests, OK.
  - `swift test --filter ShellTintTests`: 3 parameterized tests, 12 cases, passed.
  - The index gate: 0 failures, 0 warnings, after the unused `--lead-warn` alias was removed.
- 5.3: decisions, foundations, motion, charts, and screens tests use the new ids. The motion cover test reads the selected palette's `cover.deep`. The charts current-period path compares `var(--tint)` in both files. The foundations test checks the new token-board lead sentence. All pass after the mockup migration.
- Full suite on the branch (`python3 tools/run-python-tests.py`): 2315 tests, 1 failed worker. The failure was `test_design_index_charts` "palette board selected segment": the new board had dropped the cash-flow segment role. The selected segment is restored in every panel and asserted in the palette test. `test_design_index_palette` (11 tests) and `test_design_index_charts` (17 tests) pass.
- 5.4 build and lanes:
  - `./tools/build.sh` passed.
  - A dedicated Simulator was created: "Veyrandi color rebuild (27.0)", iPhone 18 Pro, iOS 27.0, UDID in `.local-output/color-sim-udid.txt`.
  - `./tools/test-ios.sh unit`: 2146 of 2146 passed. This includes the compiled-color case with high-contrast traits.
  - `./tools/test-ios.sh ui` ran while the full Python suite loaded the machine. 5 cases failed on the appearance precondition ("canvas must reach the requested appearance"), before any ink comparison. The 5 cases are rerun on their own (below).
- 5.4, isolated rerun with no other load: the five failed appearance cases and the second `ShellAddInkTests` case ran with `xcodebuild ... -only-testing` on the dedicated Simulator. Result: 6 passed, 0 failed. The earlier failures were load-related. `ShellAddInkTests` proves on an installed app that the Add label draws the dark on-tint ink in dark appearance.
- 5.4, native inspection: `xcrun simctl` screenshots of the shell (`.local-output/color-native/`) in dark, dark with Increase Contrast, light, and light with Increase Contrast.
  - Every observed system-drawn tinted control uses the explicit on-tint ink: the Add capsule, the space monogram, the selected tab, and the space subtitle text in the tint.
  - In dark appearance the ink is dark on the light tint (Slate dark, and `#C2E2FF` with IC). In light appearance it is white on the dark tint.
  - No control draws white on the light dark-mode tint.
- 5.4 is not complete:
  - The Settings toggles and the iPad sidebar selection were not inspected, because Simulator interaction access was not granted.
  - A toggle has no text on the tint, only its knob; this is reasoning, not an observation.
  - Next step: open Settings on the dedicated Simulator in dark appearance with Increase Contrast, and an iPad Simulator for the sidebar, then record the result.
- 9.3 stale-reference sweep: `rg -n -i 'harbor|lagoon|verdant|twilight|copper|#1F6F7F|#4FB0BF|#062A30|--tint-text|--tint-lead|--cv-ink' DESIGN.md docs/design .agents/skills tools Sources Tests UITests docs/features`, excluding `docs/color-palette-research.md` and `tools/tests/test_icon_export.py`.
  - Production files, mockup pages, skills, and docs: nothing remains apart from the root recovery-kit word list (`ST_KIT_WORDS`).
  - The remaining matches are of three kinds, all intended:
    - Tests that use old ids as negative inputs or absence patterns, plus the recovery-kit word "harbor".
    - The synthetic `token-matrix` fixture.
    - Handoff lines in dated history sections. A script checked the section of each match: every match is under a section dated before 2026-10-13 or under "Color system rebuild (2026-10-13)".
  - Two stale current-tense items were fixed: the hub "accepted" status pill, now Slate, and the root handoff Appearance row.

## 9. Integration

- 9.1: see section 8.
- 9.2 `./tools/check.sh`:
  - Passed before the Python suite: XcodeGen version, `check-specs.sh`, actionlint, zizmor, and gitleaks.
  - The Python suite ran 2315 tests with 2 failed workers. Both were headless-Chrome timeouts under load (`test_mockup_design_audit_p2_widgets.StaleSmallBudgetBarTests` and `test_mockup_glass_review.GlassEffectsTests.test_button_menu_morphs_from_its_button`); about 32 headless Chrome processes of other sessions were running. On their own, both pass: 2 tests, OK.
  - The remaining steps were run separately (from `verify-project.py` to `verify-coverage.py`): exit 0.
    - project and skill verification
    - `color_tokens.py --check --gate`, and `token-matrix.py --gate` for the index and the five mockups
    - the privacy-manifest lint and `lint.sh`
    - `swift test` with `-warnings-as-errors`: every bundle passed
    - production line coverage 93.13%, against a floor of 93.08%
  - `./tools/openspec.sh validate rebuild-color-system --strict --no-interactive`: valid.
- 9.4 summary:
  - The token source gate exits 0. Its minimums:
    - category color-blindness distance 0.0377 (floor 0.035)
    - category to status 0.072 (floor 0.07)
    - category to tint 0.044 (floor 0.04)
    - category hue gap 25.0 degrees (floor 25)
  - Every rendered artifact passes `token-matrix --gate` with 0 failures.
  - Native: `ShellTint` and `ShellTintInk` have four appearances. The unit lane passed 2146 of 2146. The isolated UI appearance cases passed 6 of 6.
- Not run or open:
  - Task 5.4: the toggle and iPad sidebar inspection, because Simulator interaction access was not granted.
  - Render checks of Differentiate Without Color as a separate state, Safari, VoiceOver, and native rendering of the mockups.
  - The owner questions in sections 6 and 8: the §5 tint mark at a price change, borderless sheet text buttons, the Ink-lead toolbar Add, and Russian palette names.

## Merge of main (2026-10-14) and task 5.5

- `main` gained native palette selection while this change was open: `NativePalette` with the earlier ids, and one colorset pair per palette. The merge into `feat/rebuild-color-system` had conflicts in five files:
  - `ShellTint.swift` and `ShellTintTests.swift`: rewritten to the token-source contract.
  - `test_color_asset_parity.py`: rewritten per palette.
  - `root-screens.html`: took main's new net-worth chart code, with `var(--tint)` in place of `var(--tint-lead)`.
  - `root-screens.handoff.md`: kept both dated sections.
- Tool, red then green:
  - New test `test_colorsets_cover_every_palette_and_remove_stale_palette_sets`: it failed (the list held `ShellLagoonTint`). After the change, `test_color_tokens.py` ran 20 tests, OK.
  - `--write --target colorsets` writes `ShellTint`/`ShellTintInk` (Slate) and `ShellSageTint`, `ShellStoneTint`, `ShellGraphiteTint` with their ink sets, in four appearances, and removes the earlier palette sets.
- Native, red then green (5.5):
  - `swift test --filter ShellTintTests` failed at runtime: `NativePalette.allCases` was harbor, lagoon, verdant, twilight, and copper, and the earlier palette sets had 2 entries, not 4.
  - The change: `NativePalette` is now `slate`, `sage`, `stone`, and `graphite` (default `slate`); the asset name mapping is updated; and the default is changed in `NativeAppearance` and `PrivacyCover`. The persistence and session tests and `NativeLockTests` use the new ids and the Slate dark ink `#0A1723` (8.51:1 on the dark tint; white would be 2.13:1).
  - Green: `swift test --filter 'ShellTintTests|NativeAppearanceStoreTests|NativeAppearanceSessionTests'` passed (6 and 3 tests). `test_color_asset_parity.py` ran 3 tests, OK.
  - Under the pre-release policy, a stored earlier palette id fails the strict wire decode; there is no migration.
- Checks on the merged branch:
  - `python3 tools/run-python-tests.py`: 2404 tests. Two headless Chrome timeouts in `test_root_mockup_signature` passed on rerun (36 tests, OK).
  - `./tools/build.sh` passed.
  - `./tools/test-ios.sh unit`: 2325 passed, 0 failed, 1 skipped. The skip is main's `NativeOnDeviceAnalysisTests`, which runs only with `VEYRANDI_RUN_ON_DEVICE_ANALYSIS=1`. The lane verifier rejects any skip, so the lane reports failure for that reason only.
  - The stale-reference sweep is clean apart from the intended test input.
- UI tests on a fresh iPhone Simulator, dark mode with Increase Contrast:
  - `NativeLockTests.testDarkUnlockUsesTheDarkOnTintInk` passed: the Unlock button draws the Slate dark ink.
  - Both `ShellAddInkTests` cases failed with "The tab of overview must exist". Main now opens on a setup flow, and the other session has an uncommitted fix to that test in the main checkout. Its pixel value must become `[10, 23, 35]` when it lands.

## 5.4 native inspection (2026-10-14)

- Done in the Simulator panel on "Veyrandi color rebuild (27.0)" with Increase Contrast in dark appearance, after app setup with a synthetic account:
  - Prominent tinted controls draw dark ink on the light IC tint: Create account, Save, the toolbar Add capsule, and the monogram disc.
  - "Add transaction" and the selected tab use the tint.
  - The "Hide amounts" switch on-state fills with the tint, and the white system knob keeps its shadow. No text sits on the tint. The fill stands out from the dark sheet and from the off-state track. The same holds for Graphite.
  - Settings > Color palette lists Slate (checked, default), Sage, Stone, and Graphite. Choosing Graphite applies at once.
  - Finding: in Graphite, the Settings "Save" row draws tint text that matches the label color, with no chevron or button shape. D9 asks for a non-color cue. This is native Settings work for the native owner (`NativeAppearanceSettings` and its forms), not this change's mockups.
- Not done: the iPad sidebar selection. The Simulator panel access request for the iPad was not granted. Next step: grant access to "Veyrandi color rebuild iPad (27.0)" (UDID in `.local-output/color-ipad-udid.txt`), complete setup in landscape, and inspect the selected sidebar row in dark appearance with IC.
- Landing note (2026-10-14): `UITests/ShellAddInkTests.swift` is left at main's version, because another session has an uncommitted rewrite of it for the setup flow. The only reachable peer session (veyrandi-90) does not own that rewrite, and the owning session could not be reached. Open item: when that rewrite lands, change its dark-pixel match to the Slate dark on-tint `[10, 23, 35]` (`#0A1723`), in place of the Harbor `[6, 42, 48]`. Until then, `testAddInkInDarkAppearance` checks the earlier ink value.

## 5.4 iPad sidebar (2026-10-14)

- The owner granted Simulator panel access to "Veyrandi color rebuild iPad (27.0)". The app ran in dark appearance with Increase Contrast, with an isolated test store and a synthetic account.
- The sidebar selection draws a neutral glass highlight behind the selected row ("Overview"). The row icon uses the tint, and the row text uses the label color. No text sits on a tint fill, so the sidebar needs no explicit on-tint color.
- Setup on the iPad shows the same pattern as on the phone: Create account draws dark ink on the light IC tint.
- With the phone results recorded above, the system-drawn tinted controls on iPhone and iPad are covered, and task 5.4 is complete.

## 10. Follow-up owner decisions (2026-10-14)

- 10.1: DESIGN.md §5 records the ink price-change mark with an arrow and the new price. §9 records the standalone-action capsule, the Ink-lead toolbar Add, and English palette names. The ios-charts, chart-forms, visual-system, and ios-accessibility guidance is updated and `skills-lock.json` is relocked. `test_design_md_colors.py` ran 8 tests, OK. `python3 tools/verify-skills.py` verified 44 skills. `git diff --check` is clean.
- 10.2 red: `tools/tests/test_mockup_color_followups.py` (14 tests). `RootPriceChangeTests` and `CalendarPriceChangeTests` failed: no arrow path, `fill:var(--tint)` on the mark, no `<svg>` in the calendar mark. `InkLeadToolbarAddTests` failed 8 cases: Slate Add showed `#3D5E7A`/`#FFFFFF` on the Ink lead, expected `#92B6D5`/`#0A1723`, and the IC block had no `.tb.add` rule. `StandaloneTextActionTests` failed: no `.act-shape` rule, emitters without the class, and Cover / Clear search rendered with a transparent background and a 14-15 px radius.
- 10.2 green: the price change in the `root-screens` and `upcoming-calendar` charge streams is an ink mark with `arrow.up`/`arrow.down` and the new price text, with a row-label message in EN and RU. The `ink-lead` marker in `root-screens` adds `.tb.add`. `.act-shape` (neutral `--fill` capsule, tint label; under `prefers-contrast: more` no fill and a 1 px tint outline) is on 40 tags from 33 emitters in `root-screens` and on "Show as list" in the index specimen. `upcoming-calendar`, `widgets`, `card-use-cases`, and `difference-card` have no standalone text actions (chevron, underline, own fill, dialog, glass, or menu); a calendar detector over 9 states confirms this. `test_root_mockup_signature.py` reads the combined Ink-lead selector. All six pages were regenerated for the IC fill values of commit 52e1f600. All 14 tests pass; the root, calendar, widget, catalog, and index modules pass. `color_tokens.py --check --gate` exits 0. `token-matrix.py --gate --fail-only` exits 0 on the index and the five mockups. Headless Chrome screenshots were inspected for Slate and Graphite, light and dark: the charge streams, budget Cover, "Not on the map", Clear search, the Ink-lead toolbar Add, and the index specimen. Real `prefers-contrast` emulation was not run; the IC outline is checked in the source. Dated handoff entries were added to root-screens, upcoming-calendar, widgets, card-use-cases, and difference-card.
- 10.3: `ActionCapsuleButtonStyle` (Sources/VeyrandiUI/Chrome) is applied to 48 standalone text actions in 26 VeyrandiUI files (commit a7d9b69e): AnalysisReadinessSection, AnalysisResult, AskAIPage, PlanningRoot, TransactionsRoot, EntryForm, EntrySettings, SetupView, AccountCorrectionForm, CashFlowPanel, PendingReviews, RecordMetadataForm, TransactionDetail, TransactionFilters, TrashList, BudgetForm, CashBudgetForm, GoalAssignmentForm, GoalForm, AppearanceSettings, CurrencySettings, InterfaceSettings, NotificationSettings, AddSheet, SettingsSheet, AppShell. Toolbar, menu, chevron, dialog, and already filled buttons are exempt. Under Increase Contrast, the capsule's 5.96:1 tint label on the filled capsule was below 7:1, so it uses no fill and a 1 pt tint outline; the gate models the measured IC fills (`secondarySystemFill` alpha .24 light, .40 dark) and the dark IC row `#363638`, and gates only `--label` on fills under IC (commit 52e1f600). Measured label contrast on the Simulator: Slate light 5.62, light IC 10.01, dark 4.56, dark IC 8.97; Graphite light 5.60, light IC 10.05, dark 4.52, dark IC 8.96. Unit lane (`./tools/test-ios.sh unit`): 2338 passed, 0 failed, 1 skipped (`realSyntheticAccountsProduceGroundedDurableHistory`, which needs `VEYRANDI_RUN_ON_DEVICE_ANALYSIS=1`); the lane verifier reports the skip as a failure, as on `main`.
- 10.4 checks on `feat/color-followups` after merging `main` (d12f89d1, then cb4fa83d): `python3 tools/run-python-tests.py` ran 2436 tests, 0 failed workers, after `test_mockup_design_audit_p2.AskAiPageTests.test_ai_page_controls` was changed to expect the orb Cancel capsule (D11.2). `color_tokens.py --check --gate` exits 0, and `token-matrix.py --gate --fail-only` exits 0 on the index and the five mockups. `./tools/openspec.sh validate rebuild-color-system --strict` is valid. The stale-reference sweep of 9.3 prints only dated handoff history, removal-guard tests, removed-palette fallback inputs, and the recovery-kit word. SwiftLint is clean. `swift-format lint` is clean for every Swift file on the branch; it still reports `NativeRecordActions.swift`, `NativeRecordRecoveryTests.swift`, and `NativeAppView.swift`, which fail the same way on `main` itself. Because `check.sh` stops at that step, `swift test` ran directly: 1706, 58, and 150 tests passed. `./tools/build.sh` passed after each merge. The merges added the capsule to the "Review changes" failure actions of the new cash assignment and funding use forms; their completion Done and the period "Assign cash" rows stay rows, as in the sibling forms.
- 10.4 landing (2026-10-15): the main checkout showed about 507 uncommitted files. They were stale copies of files from 2026-10-14 (every modified blob already existed in git, 365 of 375 deleted files were added by later commits, and no session claimed them). With the owner's approval the state was saved as `refs/backup/main-checkout-2026-10-15` and the tracked files were restored to HEAD. Main (up to e8ae47f6) was merged into the branch. Conflicts: DESIGN.md (main moved the subscription recipes to `docs/design/chart-recipes.md`; the recipe now names the ink price-change mark), the handoffs (both entries kept), `skills-lock.json` (relocked), and the root and calendar charge streams, where main's HTML charge dots (WC-03, PC-13) are kept and the tint triangle is replaced by the D11.1 mark. Main's new `.ft-clear` Clear and the AI progress Cancel carry `act-shape`; the AI evidence pill is now icon-only and exempt. 62 more native buttons from main got the capsule (commits b53616e9, 6c350b96) under the same exemptions. Checks: `./tools/lint.sh` clean, `./tools/build.sh` passed, color gates 0 failures on six pages, `verify-skills.py` 44 skills. Full Python suite: 2633 tests; 4 workers failed, 3 from Chrome timeouts at load average 140 (pass when rerun) and 3 test expectations updated for the merged design (`test_mockup_color_followups`, `test_root_mockup_audit_oct14_pc` PC-13); the rerun of each failed test passed.
