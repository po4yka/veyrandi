# Evidence

Snapshot: working tree on `main` (dbf3c51f plus other sessions' uncommitted shell work, which this change does not touch). Commands ran from the repository root on 2026-10-17.

## Slices 1 and 2: run markup and Voice listening (template tests)

Test: `tools/tests/test_root_mockup_orb_unify.py` (`test_text_card_and_file_runs_show_the_orb_and_no_bar`, `test_voice_listening_shows_the_listening_orb_and_follows_the_words`, `test_the_open_sheet_owns_the_one_active_indicator`, `test_source_has_one_indicator_and_the_surface_ink`).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_orb_unify.py'`

- Red (before the mockup edit): `Ran 4 tests, FAILED (failures=4)`. Expected and observed: the run bodies had no `canvas[data-thinking-orb]`, `recVoiceLevel is not defined`, `orbTarget is not defined`, and the source still held `rec-pulse` and `recGlyph('waveform')`.
- Two test corrections after the first red (not weakened assertions): the sheet test shadowed the harness `page` binding and opened Add through the toolbar, which the Ask AI page does not show (it now calls `handleAction('add')`); the file run on the device route has no Send step; the export sheet's measured bar stays, so the source rule checks the indeterminate `progressbar aria-busy` pattern instead of the class name.
- Green: `Ran 4 tests in 32.973s, OK`.

## Slice 3: adapter tint and level (lifecycle harness)

Harness: `tools/tests/orb_player_runtime.cjs` (new assertions: `source-atop` with the tint and restored `source-over`, no composite without a tint, the transform scale 2.2 at level 1 and 2 at rest with DPR 2).

Command: `node tools/tests/orb_player_runtime.cjs`

- Red (before the adapter edit): `AssertionError ... the tint composites over the marks` (`fills.at(-1)` was `undefined`).
- Green: `Lifecycle: visibility, pause, background, Reduce Motion, resume, disposal passed`.
- Embed: `python3 tools/embed-thinking-orbs.py --write`, then `python3 tools/embed-thinking-orbs.py` exits 0. The engine file and `engine.sha256` are unchanged.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_orbs.py'`: `Ran 4 tests, OK` (the processing example, states and sizes, integrity and lifecycle, upstream frames).

## Gates

- `python3 tools/color_tokens.py --check --gate`: no drift (no token changed).
- `python3 .agents/skills/ios-html-mockup/scripts/token-matrix.py docs/design/mockups/root-screens.html --gate --fail-only`: `Gate: 0 failure(s), 0 warning(s)`.
- Ink against the surfaces the orb sits on (computed from `color-tokens.json`, fill2 composited over bg): ink on bg 16.4:1 or more, ink on fill2 14.2:1 or more, on-tint on tint 6.7:1 or more, for Slate, Sage, Stone, and Graphite in light and dark. Floor 3:1.
- `./tools/openspec.sh validate unify-ai-processing-indicator --strict --no-interactive`: valid.
- `git diff --check`: clean.
- `python3 tools/run-python-tests.py`: `Ran 2973 tests in 186 workers; 3 failed workers`. Two failures are `test_verify_project` (a stale `project.pbxproj` from another session's untracked `Tests/VeyrandiCoreTests/Primitives/FinancialDateCodableTests.swift`; not this change). One is `test_ai_session_workflows` with a 3000 ms script timeout under the parallel load; alone, `python3 -m unittest discover -s tools/tests -p 'test_ai_session_workflows.py'` gives `Ran 14 tests in 5.573s, OK`.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN)

- Text card run: light L, dark L, light xxL. The ink orb sits next to "Reading your text", the field and the docked Stop are unchanged, nothing overflows. Computed canvas color `rgb(27, 32, 37)` in light and `rgb(232, 240, 246)` in dark.
- Voice listening: light L. The white orb (`rgb(255, 255, 255)`) at 64 pt inside the tint disc, the timer and the live transcript under it; two zooms one second apart show moved dots; `recVoiceLevel()` read 1 right after a word.
- Not run in the browser: Reduce Motion for the new runs (harness only), RU, iPad, the receipt run, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes. The handoff names the native inputs (a level parameter on `ThinkingOrb` in `.listening`, the on-tint color inside a tinted disc).
