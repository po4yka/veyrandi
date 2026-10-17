# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: computed questions

Test: `tools/tests/test_root_mockup_ai_suggestions.py` (`test_three_questions_come_from_the_scope_and_start_a_run`, `test_hidden_amounts_week_scope_and_russian`, `test_suggestions_sit_above_the_composer`).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_suggestions.py'`

- Red (before the mockup edit): `FAILED (failures=3)`: the page listed `ai-example` and `ai-example-move` only, no anchoring rule in the stylesheet, and no computed sentence.
- One test correction after the first green attempt (not a weakened assertion): the Week scope's largest category is Groceries, not Housing; the test now asserts the sentence form.
- Green: `Ran 3 tests, OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'`: `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_signature.py'`: one test changed on purpose (`test_empty_page_has_scope_suggestions_and_composer_and_no_review_controls` lists the four actions); then `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py'`: first `Ran 551 tests, FAILED (failures=2)`: the idle-state shortcut test counted two suggestion rows (now four, changed on purpose), and the handler-key hygiene test found `ai-ask` inside the trust lane; the handler moved to the Analytics lane. Then the two tests pass alone (`-k every_state_shortcut -k action_handler_keys`: `OK`).

## Gates

- `./tools/openspec.sh validate compute-ask-ai-suggestions --strict --no-interactive`: valid.
- `git diff --check`: clean.
- No color token changed.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- After a reload: four rows, the computed sentences with the Eating out chip, the group anchored above the composer (199 pt free above, 32 pt to the composer top), hidden mode without figures. The pane was hidden during the screenshot step, so the geometry and texts were read through script.
- Not run: RU render, dark, xxL, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes.
