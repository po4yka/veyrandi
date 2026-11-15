# Tasks

## 1. Requirements

- [x] 1.1 Keep the requirements of the 64 open native gaps in
  `openspec/changes/complete-native-ui-inventory/open-gap-requirements.md`.
  Check: a script finds all 64 row keys, none missing, extra, or duplicated.
- [x] 1.2 Write the spec deltas: 1 added, 6 modified, 77 removed requirements.
  Check: `./tools/openspec.sh validate retire-html-mockups --strict --no-interactive`.
- [x] 1.3 Give `fix-native-manual-rate-metadata-contrast` the same native
  Increase Contrast scenario as this change.
- [x] 1.4 Archive the four mockup-only changes first (owner decision
  2026-11-15) and remove their 8 requirements here. Check: strict validation
  of this change passes.
- [x] 1.5 Resolve the other overlaps in design.md, Decisions item 4. In
  `complete-native-ui-inventory`, rename "Capital and repayment mockup review" to
  "Capital and repayment review" (subject "The app") and "Debt priority and portfolio
  targets in the mockup" to "Debt priority and portfolio targets": the app implements
  both (tasks 4.3f and 4.3g). Remove "Reuse mockup selector syntax without caching
  mutable DOM results" from `correct-native-validation-execution`, and the mockup or
  HTML clause from its app-shell scenario and from `fix-native-settings-page-sizing`,
  `fix-native-financial-caption-contrast`, and `implement-native-charts`. Check: each
  of the five changes validates; `tools/check-specs.sh` passes.

## 2. Guides

- [x] 2.1 Rewrite `DESIGN.md` (the mockup and design index paragraphs),
  `AGENTS.md` (replace the two mockup rows of the task table with one
  `ios-ui-prototype` row), `README.md`, `docs/design/AGENTS.md`,
  `docs/design/README.md`, the mockup mentions in `docs/design/spec/`, and the
  broken catalog links in `decision-log.md` and `shader-motion-research.md`.
  `docs/design/CLAUDE.md` only imports `AGENTS.md` and needs no change.
  Check: the unit tests that read these files pass (`test_design_md_colors`,
  `test_skill_integrity`, `test_code_quality`, `test_skill_trigger_eval`,
  `test_screen_text_lint`, `test_calendar_audit_oct14`,
  `test_widgets_audit_oct14`, `test_artwork_lfs`, `test_visual_tell_gate`).
- [x] 2.2 Rewrite `docs/testing.md`, `docs/ci.md`, `docs/agent-workflow.md`,
  `docs/development-workflow.md` (also the mockup browser install line), and
  `docs/code-quality.md`. `docs/skills.md` moves to task 3.4, because
  `tools/verify-skills.py` requires a table row for each installed skill.

## 3. Skills and agents

- [x] 3.1 Delete `.agents/skills/ios-html-mockup` and
  `.agents/skills/ios-mockup-implementation`. Move `taste-review.md`,
  `design-research.md`, `critique.md`, and `selling-screens.md` into
  `.agents/skills/design-review/references/` with native evidence in place of
  mockup evidence, and move their license credits to the `design-review` row of
  `docs/skills.md`. The component crosswalk is not kept: its native column only
  indexes code that a search finds.
- [x] 3.2 Delete the vendored `html`, `html-diagram`, `html-plan`,
  `html-prototype`, `html-wireframe`, and `design-artifact` skills (one upstream
  collection) and their `skills-lock.json` entries; remove the `html` route in
  `tools/verify-skills.py`.
- [x] 3.3 Remove the mockup steps from the other skills and both
  `design-reviewer` agents, and update `docs/skills/trigger-evals/cases.json`.
  Move the Places report section of the root handoff to
  `ios-mapkit/references/places-report.md` and the Live Activity sections of the
  widget handoff to `widget-generator/veyrandi-live-activity.md`, word for word.
  The `.codex/rules/veyrandi.rules` entries go with their tools in task 4.1.
- [x] 3.4 Remove the deleted skills and the mockup routes from `docs/skills.md`.
  Check: `python3 tools/verify-skills.py` exits 0; `test_skill_trigger_eval`,
  `test_skill_integrity`, `test_test_lanes`, `test_screen_text_lint`,
  `test_visual_tell_gate`, and `test_agent_hooks` pass.
- [x] 3.5 Because the token-matrix script left with the skill, remove the
  token-matrix loop from `tools/check.sh` now (part of task 4.5), point the
  `test_test_lanes` check harness at the screen text, visual tell, and color
  token checks, and delete the 7 tests that read the deleted skill files
  (`test_component_crosswalk`, `test_token_matrix`, `test_mockup_review_scripts`,
  `render_audit_dom.cjs`, `test_mockup_design_audit_p2`,
  `test_mockup_design_audit_p2_catalogs`, `test_mockup_device_chrome`).

## 4. Tools, tests, and CI

- [x] 4.1 Delete the HTML-only tools and their `.codex/rules/veyrandi.rules` entries:
  `mockup_browser.py`, `mockup-browser.json`, `mockup_shots.py`, `parity_check.py`,
  `native-chrome-probe*`, `embed-thinking-orbs.py`, `design_review_eval.py`,
  `design_tokens_export.py`, `motion_tokens.py`, `tests/mockup_runtime.cjs`.
- [x] 4.2 Remove the page targets of `tools/color_tokens.py` (only `colorsets` stays), the
  mockup input of `tools/screen_text_lint.py` and its two allow entries that matched only
  mockup copy, and the mockup screen-text and handoff checks of `tools/agent-hooks.py`.
  The hook tests now use String Catalog edits.
- [x] 4.3 SwiftLint already gates gradients (`native_gradient`), shadows (`native_shadow`), and
  off-scale padding (`native_spacing_scale`). Add `native_repeat_forever` for the endless loop
  and retire `tools/visual_tell_gate.py`, its allow file, and its test, so each tell has one
  checker. The taste review, `design-review`, the agent, and `docs/skills.md` name the lint.
- [x] 4.4 Delete every Python test and helper that reads a mockup, the design index, or the
  mockup browser (about 150 files, including the `test_*_workflows`, `test_matrix_*`, and
  `chrome_*` helpers), and `UITests/ParityTreeExport.swift` with its opt-in lane handling in
  `tools/ci-ios.py` and `tools/test-ios.sh`; regenerate the project with
  `python3 tools/verify-project.py --write`.
- [x] 4.5 Remove the mockup-browser step from `.github/workflows/ci.yml` and the
  mockup-browser, motion token, and token export lines of `tools/check.sh`.
  Checks: `tools/run-python-tests.py` ran 482 tests with one failure,
  `test_xcode_workers.test_build_limits_workers`, which fails the same way on HEAD;
  `./tools/lint.sh` reports two `line_length` errors in files that this change does not
  touch and no `native_repeat_forever` hit; `verify-project.py`, `verify-skills.py`,
  `color_tokens.py --check --gate`, `screen_text_lint.py --check`, and `actionlint` pass.

## 5. Files and comments

- [x] 5.1 Delete `docs/design/mockups/`, `docs/design/index.html`,
  `docs/design/vendor/`, `docs/design/motion-tokens.json`,
  `docs/design/tokens.dtcg.json`, and `docs/design/review-evals/`. Drop the mockup
  sentence of `docs/purchase-decisions/screen.md`. The archived artwork study pages keep
  their footer link to the old design index: `test_artwork_lfs` checks their recorded
  hashes, so they stay byte-identical.
- [x] 5.2 Replace the mockup identifiers in 33 Swift and test doc comments with the
  DESIGN.md section or plain words. Comments only; `RecordEntryHandoff`,
  `externalHandoff`, and `manualHandoff` are code names and stay.

## 6. Checks

- [x] 6.1 `rg -i 'mockup|\.html'` outside `openspec/changes/archive/`,
  `plans/`, `artwork/`, `docs/brand-research/`, completed tasks, and this
  change finds nothing that a tool or a guide still reads.
  After the archive (2026-11-15): no tool, CI step, test, code, or hook names a mockup.
  The remaining matches are history (decision log, research, active change evidence),
  generic words (an icon presentation mockup), the moved Places report and Live Activity
  sections, the new rule, and two capital requirements that
  `complete-native-ui-inventory` removes when it archives.
- [x] 6.2 Run `tools/check.sh` once, the color token tests, and an app build.
  2026-11-15, uncommitted tree: `./tools/build.sh` exit 0 (ad-hoc signed Simulator build).
  The first `mise exec -- ./tools/check.sh` run failed on problems that HEAD already had.
  Fixes, outside the mockup scope but needed for a green gate:
  - two long lines (`NativeTransactionRow.swift`, `HeroFigureTests.swift`), formatted by swift-format;
  - the stale signing expectation of `test_xcode_workers` for `build.sh`, which is signed ad hoc
    since commit `16481cf6`;
  - the outdated "Root toolbar" and "More menu" blocks of the `app-shell` deltas of
    `add-app-navigation-shell` and `complete-native-ui-inventory` (the main spec is newer);
  - the dropped browser tasks of the four archived mockup-only changes, moved from `tasks.md`
    to a dated note in their `evidence.md`;
  - an unused `public import` in `NativeOverviewSampleExtras.swift` and two unneeded `try`
    marks in `NativeAutomaticBackupTests.swift` and `NativeSyncDevicesTests.swift`.
  The last run: `check.sh` exit 0; the package tests passed; production line coverage 95.77%
  (floor 95.75%). The `VeyrandiUITests` target was not built.
- [x] 6.3 If `fix-native-manual-rate-metadata-contrast` archived first, copy
  its two manual-rate scenarios into the "Contrast floors" block here. Not needed: that
  change is still active, so this change archives first, and that change later adds its
  scenarios to the same native block.
- [x] 6.4 Validate this change strictly, archive it, and run `npm run spec:check`.
  Strict validation passed; the archive applied 1 added, 6 modified, and 77 removed
  requirements; `npm run spec:check` passed.
- [x] 6.5 Edit the Purpose of `openspec/specs/color-system/spec.md`: the token source
  feeds the native color sets, not design artifacts (a delta cannot change a Purpose).
