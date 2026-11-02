# Evidence

Commands ran from the repository root on 2026-10-18.

## Slice 1: lead link

Test: `tools/tests/test_root_mockup_ai_runs_link.py` (`test_no_link_before_the_first_run`, `test_after_a_run_the_lead_holds_the_link_and_the_conversation_holds_no_row`, `test_the_link_opens_the_runs_page_and_the_count_follows_a_second_run`, `test_the_link_stays_in_the_lead_when_the_route_is_off`, `test_russian`, `test_the_link_is_a_44_point_tertiary_text_link_and_settings_keeps_its_row`).

Command: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_runs_link.py'`

- Red (before the mockup edit): `Ran 6 tests`, `FAILED (failures=5)`. Only the no-link-before-a-run test passed. The others found no `.lead .ai-runs`, the old row in the page body, no `.lead>button.ai-runs` rule, and no `AV-10` marker. Two assertions were then rewritten (the harness renders markup only and has no `contains` or `compareDocumentPosition`; they now compare positions in the lead markup). This is a harness correction, not a weakened claim.
- Green: `Ran 6 tests in 11.254s`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_ai_session_workflows.py'`: `Ran 14 tests`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_suggestions.py'`: `Ran 3 tests`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'`: `Ran 3 tests`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py' -k AiTrust -k AiEvidence -k P1Hygiene`: `Ran 98 tests`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_audit_oct14_as.py'`: first `Ran 28 tests`, `FAILED (failures=1)`: AS-3 (`test_ask_ai_opens_on_the_conversation_and_keeps_the_settings_rows_in_settings`) asserted the row between the answer and the composer. Changed on purpose: it now asserts no `ax-history` in the page body and the `.ai-runs` link in the lead after the route line. Then `Ran 28 tests`, `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_signature.py'`: `Ran 150 tests`, `FAILED (failures=1)`: `SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file`. This failure comes from another session's uncommitted scan-band code and is not part of this change. All other signature tests pass.

## Gates

- `./tools/openspec.sh validate move-ask-ai-runs-link --strict --no-interactive`: `Change 'move-ask-ai-runs-link' is valid`.
- `git diff --check`: clean.
- No color token changed.

## Browser

Not run. No browser was available in this session. The 44 pt target, the link under the route line, the Russian text wrapping, xxL, and dark are not rendered.

## Native

TDD for native code is not applicable: no Swift source changes. The native candidate is in the root handoff.
