# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: the accumulating progress line

Test: `tools/tests/test_root_mockup_ai_phase_line.py` (6 tests: `test_the_line_gathers_read_sent_and_checking_on_a_cloud_route`, `test_the_device_route_has_no_sent_part`, `test_the_count_follows_the_claims_hidden_mode_and_an_empty_scope`, `test_an_empty_scope_has_nothing_to_check`, `test_russian_has_every_part`, `test_the_draft_tag_gives_way_to_the_provenance_footer`).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_phase_line.py'`

- Red (before the mockup edit): `FAILED (failures=4)` of 5 tests at that time. The cloud and device tests failed on the old line (`'Reading 23 records'` instead of `'Read 23 records'` and no sent or checking part). The count and Russian tests failed with `ReferenceError: anAmounts is not defined`. The Draft tag handover test already passed, as expected: the behavior existed and the test pins it. An earlier run also failed on a helper that read the first line (the harness DOM has no usable `firstChild`); that was a test defect, fixed before the red run above.
- Fixes during green: the Russian test needed `OpenAI` in the `no_english` allow list; the empty-scope case moved into its own test because the first version changed the scope in the middle of a run, which the run does not read.
- Green: `Ran 6 tests in 4.860s`, `OK`. The answer id assertion was added afterward; the final file ran `Ran 6 tests in 23.643s`, `OK`, while other sessions loaded the machine.

## Expectations changed on purpose

- `test_root_mockup_p1.py`, `test_hold_pace_advances_one_phase_per_step_with_orb_state_and_status_text`: `'Reading 23 records'` is now `'Read 23 records'`.
- `test_root_mockup_signature.py`, the Ask AI progress row text: `'Preparing the requestReading 23 recordsCancel'` is now `'Preparing the requestRead 23 recordsCancel'`.

No assertion was removed or weakened.

## Other modules (after the change)

- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'`: `Ran 28 tests in 62.993s`, `OK` (the AS-5 copy scan passes with the new strings).
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'`: `Ran 3 tests in 5.484s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_signature.py'`: `Ran 150 tests in 230.665s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py' -k AiTrust -k AiEvidence`: `Ran 88 tests in 162.125s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_mockup_design_audit_p2.py'`: `Ran 32 tests in 45.364s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_ai_session_workflows.py'`: `Ran 14 tests in 20.108s`, `OK`.
- The full `test_root_mockup_p1.py` module and `./tools/check.sh` were not run.

## Gates

- `./tools/openspec.sh validate accumulate-ask-ai-phase-line --strict --no-interactive`: valid.
- `git diff --check` on the mockup, the handoff, and `tools/tests`: clean.
- No color token changed; no token gate needed.

## Browser

Browser rendering was not run in this session. The checks above read rendered markup through the Node harness only. Not run: the width of the longest cloud line at xxL and in Russian, dark, Reduce Motion, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes. The handoff section "Ask AI progress line accumulates what was established (2026-10-17)" names the native candidate.
