# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: the AI mark and the route glyphs

Tests: `tools/tests/test_root_mockup_ai_mark.py` (3 tests) and the new assertions in `tools/tests/orb_player_runtime.cjs`.

- Red (before the edits): `test_no_sparkle_in_the_app_layer` found `sf('sparkles')`; `test_data_path_lines_carry_the_glyph_of_their_route` failed (first with a harness timeout while transferring the glyph path, then rewritten to compare inside the page); `test_toolbar_and_settings_rows_carry_the_orb_mark` found no mark. The harness had no `drawThinkingOrbMark`.
- Two test corrections after the first run (not weakened assertions): Settings opens through the avatar action `st-open`, and the On-device model row is read through its builder `aitRouteGroup()` because the AI page does not list it.
- Green: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_mark.py'`: `Ran 3 tests, OK`; `node tools/tests/orb_player_runtime.cjs`: passed.
- `python3 tools/embed-thinking-orbs.py --write`, then the check exits 0; the engine file and its hash are unchanged.
- Modules: `test_root_mockup_orbs.py` `Ran 4 tests, OK`; `test_root_mockup_orb_unify.py` `Ran 4 tests, OK`; `test_root_mockup_settings.py` `Ran 92 tests, OK`; `test_root_mockup_audit_oct14_as.py` `Ran 28 tests, OK`; `test_root_mockup_records.py` `Ran 454 tests in 892.935s, OK`.

## Gates

- `./tools/openspec.sh validate adopt-orb-ai-mark --strict --no-interactive`: valid.
- `git diff --check` on this change's files: clean.
- No color token changed; the mark draws in the existing `--ink` token.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- The Ask AI toolbar capsule shows the orb mark before its label: 212 inked pixels on the 40 by 40 device-pixel canvas, computed color `rgb(27, 32, 37)`, accessible name "Ask AI", no `svg.sf` inside. The AI analysis row of the Settings sheet carries the mark.
- Not run: dark, xxL, RU, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes.
