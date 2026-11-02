# Evidence

Commands ran from the repository root on 2026-10-18. Browser rendering is not run: the work used the Node harness, which renders markup and dispatches events and does not check layout.

## Slice 1: the microphone, the question mode, and Ask

Test: `tools/tests/test_root_mockup_ai_voice_question.py` (11 tests).

- Red (before the edit): `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_voice_question.py'` ran 10 tests (the empty transcript test came later): `FAILED (failures=8, errors=1)`. Every failure was `missing ai-voice` (no microphone in the composer). The Off route test passed already, as a guard that the microphone does not appear without a composer.
- Green: the same command: `Ran 11 tests in 9.509s`, `OK`.
- Intermediate corrections of the test, not of the expectation of the contract: the harness renders a `textarea` as text, so the field is read with `textContent`; the composer is empty after a question as after a typed one (`aitMake` clears it); `aitKeep` does not keep a question with digits while amounts are hidden, so the hidden-mode check asserts that the bubble holds no digit and that the run received the question.

## Neighbor modules

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_voice_stage.py'`: `Ran 2 tests in 4.212s`, `OK`.
- `-p 'test_root_mockup_audit_oct14_as.py'`: `Ran 28 tests in 21.467s`, `OK`.
- `-p 'test_root_mockup_p1.py' -k AiTrust -k P1Hygiene`: `Ran 52 tests in 38.689s`, `OK` (includes `test_action_handler_keys_are_unique_and_the_lane_keys_carry_its_prefix`).
- `-p 'test_root_mockup_records.py' -k voice -k Voice`: `Ran 55 tests in 64.719s`, `OK`. The full records module was not run: no records expectation changed.
- `-p 'test_root_mockup_signature.py'`: `Ran 150 tests in 106.448s`, `FAILED (failures=1)`. The failure is `SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file`: it finds `duration: 1200` in the scan sweep (`band.animate(...)`) that another session added to `root-screens.html` and has not committed. It is not in a hunk of this change. The other 149 tests pass.
- Also green: `test_root_mockup_localization.py` (13), `test_root_mockup_actions.py` (14), `test_root_mockup_settings.py` (92), `test_root_mockup_orb_unify.py` (4), `test_root_mockup_audit_oct15_r2f.py` (13), `test_calendar_audit_oct14.py` (13), `test_mockup_design_audit_p1.py` (22), `test_mockup_design_audit_p2_widgets.py` (14), `test_mockup_card_catalogs_audit.py` (48), `test_mockup_optional_fields.py` (5), `test_design_index*.py` (79).
- Not run: `python3 tools/run-python-tests.py` (the whole suite), `./tools/check.sh`.

## Gates

- `./tools/openspec.sh validate add-ask-ai-voice-question --strict --no-interactive`: valid.
- `git diff --check` on this change's files: clean.
- No color token changed: the microphone uses `--label2`, the color of the composer placeholder.

## Browser

Not run. The microphone inside the composer pill, its 44 pt target, the title in RU, wrapping at xxL, light and dark, VoiceOver, and Reduce Motion are unchecked.

## Native

TDD for native code is not applicable: no Swift source changes. The native candidate is proposed in the root handoff section "Ask AI: a spoken question from the composer (2026-10-18)".
