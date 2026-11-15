# Evidence

Commands ran from the repository root on 2026-10-18.

## Slice 1: the header row, the one caption, no Change route

Test: `tools/tests/test_root_mockup_voice_transcript.py` (8 tests).

- Red (before the edit): `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_voice_transcript.py'` gave `Ran 8 tests`, `FAILED (failures=3, errors=3)`. The entry mode and the question mode found no `.rec-fhead` (header `None`), and the stylesheet had no `.rec-fhead` rule. The cloud route, hidden mode, and Russian tests errored on the missing header. The Text card test and the Record again test passed before the edit because they pin behavior that must not change.
- Green: the same command gives `Ran 8 tests in 2.909s`, `OK`.

## Neighbor modules

- `-p 'test_root_mockup_voice_stage.py'`: `Ran 2 tests in 1.198s`, `OK`.
- `-p 'test_root_mockup_ai_voice_question.py'`: `Ran 11 tests in 6.809s`, `OK`.
- `-p 'test_root_mockup_ai_mark.py'`: `Ran 3 tests in 0.823s`, `OK` (it reads the glyph of `.rec-path` on the Voice sheet).
- `-p 'test_root_mockup_orb_unify.py'`: `Ran 4 tests in 2.491s`, `OK`.
- `-p 'test_root_mockup_audit_oct15_r3sheets.py'`: `Ran 3 tests in 0.676s`, `OK` (the idle Voice stage keeps the route line and its Change route link).
- `-p 'test_root_mockup_audit_r2_flows_entry.py'`: `Ran 36 tests in 16.793s`, `OK` (the capsule rule for `rec-voice-again` still exists, and the new rule overrides it in the header).
- `-p 'test_root_mockup_records.py' -k voice -k Voice -k text_card -k rec_path`: `Ran 55 tests in 37.803s`, `OK`. This covers the four records tests that reach the transcript phase.

- `python3 tools/run-python-tests.py` (whole suite): `Ran 3064 tests in 192 workers; 4 failed workers; 0 import errors.` The four failures are not from this change: `test_chrome_cleanup_failures` (group denial), `test_test_lanes.PackageCheckCommandTests` (2 tests), `test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file` (another session's uncommitted scan-band code), and `test_root_mockup_audit_p2...test_record_back_restores_source_scope_scroll_and_focus`, which hit its 20 s subprocess timeout under load and passes alone (`Ran 1 test in 2.217s`, `OK`).

## Expectations changed on purpose

None. No existing test expected `rec-fix:route` in the Voice transcript phase; the Text card, the idle Voice stage, and `recWhyBody` keep it. The full records module was not run because no records expectation changed.

## Gates

- `./tools/openspec.sh validate refine-voice-transcript-layout --strict --no-interactive`: valid.
- Every changed hunk of `docs/design/mockups/root-screens.html` has the text `AV-19` on an added line (5 hunks).
- No color token changed; the label uses `--label2` and the button uses `--tint`.

## Browser

Not run. No browser was available in the authoring session. Not checked: the row alignment with the field text, the 44 pt target, RU wrapping at the iPhone width, xxL, dark, VoiceOver order.

## Native

TDD for native code is not applicable: no Swift source changes.

## Dropped task (2026-11-15)

This task did not run: "2.2 Render the transcript phase in a browser (light L, EN and RU, larger text) and record the result. Not run: no browser was available in the authoring session." The owner retired the HTML mockups on 2026-11-15 (`retire-html-mockups`) and chose to archive this change first, so the task was removed from `tasks.md` at the archive.
