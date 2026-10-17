# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: the provenance footer

Test: `tools/tests/test_root_mockup_ai_provenance.py` (`test_the_answer_names_its_check_route_and_count_once`, `test_corrected_cloud_empty_and_russian`).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'`

- Red (before the mockup edit): `FAILED (failures=1)` with `'NoneType' object is not subscriptable` (no `.aie-prov` in the answer) in the first test; the second test could not run its later questions through the suggestions and was rewritten to the P1 `answer()` helper before green.
- Green: `Ran 2 tests in 7.319s, OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'`: `Ran 28 tests, OK` (the AS-27 Details behavior is unchanged).
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py'`: `Ran 551 tests in 461.510s, OK`.

## Gates

- `./tools/openspec.sh validate add-ask-ai-provenance --strict --no-interactive`: valid.
- `git diff --check`: clean.
- No color token changed; no token gate needed.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- The September answer shows the footer under its two claims: the check glyph and "Checked against 23 records · On this iPhone"; Details sits below it.
- Not run: RU, dark, xxL, Reduce Motion in the browser, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes. The handoff names the native candidate.
