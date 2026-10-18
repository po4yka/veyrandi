# Evidence

Commands ran from the repository root on 2026-10-18.

## Slice 1: the route promise once per surface

Test: `tools/tests/test_root_mockup_route_promise.py` (6 tests).

- Red (before the edit): `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_route_promise.py'`: `Ran 6 tests, FAILED (failures=3)`. The review sheet carried the long sentence on the first cloud route (`[1, 0] != [0, 0]`), the Key rejected banner carried the short sentence (`[0, 1] != [0, 0]`), and the Russian review sheet carried it. The Settings page, failures with a retry or route action, the second attempt page, the unavailable and canceled states already passed, and are pinned as the behavior to keep. Two earlier red results were test setup errors (the Settings page is a sheet, so its text is read from the dialog; the offline case needs a run without a prior approval) and were fixed in the test, not in an assertion.
- Green: same command: `Ran 6 tests, OK`.
- Other modules after the edit: `test_root_mockup_review_envelope.py` `Ran 2 tests, OK`; `test_root_mockup_settings.py` `Ran 92 tests, OK`; `test_root_mockup_audit_oct14_as.py` `Ran 28 tests, OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py' -k AiTrust -k AiEvidence -k P1Hygiene`: first `Ran 98 tests, FAILED (failures=2)`; both failures are expectations that this change moves on purpose: the review test listed the long sentence among the sheet texts, and the failure-kinds test expected the short sentence for the rejected key. Both were changed (the sentence removed from the sheet list; the key case asserts its absence). Then `Ran 98 tests, OK`. `-k whole_surface_is_russian -k copy_keys` `Ran 4 tests, OK`.

## Gates

- `./tools/openspec.sh validate state-route-promise-once --strict --no-interactive`: `Change 'state-route-promise-once' is valid`.
- `git diff --check` on the tracked files of this change: clean; the new files have no trailing whitespace (`rg -n ' +$'` finds none).
- No color token changed and no string was added.

## Browser

Not run: no browser was available. The change removes one paragraph from a sheet and one sentence from a banner; shorter sheet and banner wrapping, dark, xxL, and VoiceOver are unchecked.

## Native

TDD for native code is not applicable: no Swift source changes.
