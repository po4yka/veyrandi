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

## Rendering-state regression found by the integration gate

- The full repository check on published main `3cf5f669` plus the LFS validator
  regression ran 3,009 Python tests and failed in two workers. History restore
  compared unequal results because rendering added `provDrawn` to `AIR.result`
  after history captured its snapshot. The audit for default AI routes also kept
  the obsolete two-row expectation after the approved three-question change.
- Added `test_render_preserves_answer_data_and_keeps_later_presentations_static`.
  Red: `mise exec -- python3 -m unittest discover -s tools/tests -p
  test_root_mockup_ai_provenance.py` ran three tests and failed on the complete
  answer/history equality assertion. Log: `.local-output/artwork-lfs-provenance-red.log`.
- Rendering now keeps shown answer IDs in UI state, separate from answer data.
  The audit now asserts the exact four authorized actions (three questions and
  one change request), rather than an obsolete row count. No assertion was removed.
- Green: `mise exec -- env PYTHONPATH=tools/tests python3 -m unittest
  test_root_mockup_ai_provenance test_ai_session_workflows test_mockup_audit_oct13
  test_root_mockup_ai_suggestions -v`: 25 tests passed in 22.102 seconds.
  This covers history restore, complete result equality, hidden amounts, language
  changes, first-draw behavior, and the current suggestions contract.
- Pinned Chrome rendered the device-route answer at light L and xxL. Both showed
  the expected 23-record provenance footer with status semantics and no horizontal
  overflow or JavaScript errors. Screenshots inspected in
  `.local-output/lfs-provenance-review/`; the footer and Details were visible.
  This is HTML evidence only; no native acceptance is claimed.
- Included subsequent published main `97a60441` (Voice stage and its evidence)
  before the next full gate. The next full gate is pending at this checkpoint.

- Independent render critique completed two rounds. Both returned scores
  `[4, 5, 4, 4, 4, 4, 4, 4, 5, 4, 3]`: ten of eleven at least four,
  none below three. No in-scope render defect remained. The existing small blue
  space-label fragment under the back button at xxL is outside this rendering-state
  fix. Still images do not establish animation timing or native acceptance.
- The combined full check ran all 3,012 Python tests in 189 workers with zero
  failed workers and zero import errors. Swift execution then failed in
  `DifferenceCardRenderTests`: Vision returned `e5rtError` code 13 while creating
  a precompiled compute operation, before OCR assertions. Other Swift targets
  passed. This run is not a green repository gate; OCR diagnosis is pending.

- Final combined gate passed: `BUILD_GATE_TIMEOUT=14400 CARGO_BUILD_JOBS=4 CMAKE_BUILD_PARALLEL_LEVEL=4 build-gate -- mise exec -- ./tools/check.sh` exited 0. All 112 OpenSpec items, 3,012 Python tests (189 workers, zero failures/import errors), and 2,758 Swift tests passed. Production coverage was 94.06% (39,135/41,608 lines), above the 94.02% floor. Log: `.local-output/artwork-lfs-check-stable-child.log`.
