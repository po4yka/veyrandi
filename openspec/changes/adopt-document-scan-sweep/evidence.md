# Evidence

## Scope

HTML mockup and template tests only. TDD applies to the rendered run markup and the mount behavior in the Node harness; the band motion is browser-only and recorded below. No native change.

## Observed red and green

- `./tools/openspec.sh validate adopt-document-scan-sweep --strict --no-interactive`: valid before and after implementation.
- Red: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_document_sweep.py'` ran 6 tests, 5 failed (no band, the orb still in the file and receipt runs, no `.still` rule, no `recSweepMount`); the Text card test passed as expected. `test_root_mockup_orb_unify.py`, changed first to expect no orb for a file run, failed on that expectation.
- Green: after the change to `recRxRunBody`, the sweep CSS, and `recSweepMount` in `render`, the document module passed (6) and the orb-unify module passed (4; one assertion was corrected to read the missing dataset key with `get`, because JSON drops an undefined value).
- Committed main plus only this change's root hunks and tests, in a local clone: `test_root_mockup_document_sweep` (6), `test_root_mockup_orb_unify` (4), and `test_root_mockup_orbs` (4) pass. The live checkout also holds another session's open hunks in the Text card and Voice areas; this change's three hunks (the CSS block, the render mount, `recRxRunBody` and `recSweepMount`) are staged alone.
- Related suites in the live checkout, all green: `test_root_mockup_orbs` (4), `test_root_mockup_voice_stage` (2), `test_root_mockup_ai_settings_preview` (2), `test_matrix_privacy` (2), `test_root_mockup_shaderfx` (7), `test_mockup_motion_effects` (6), `test_design_index*` (79), `test_root_mockup_records` (454), `test_root_mockup_p1` (551). Gates: `color_tokens.py --check --gate` green, the token matrix on the root 0 failures, `git diff --check` clean.

## Browser inspection (2026-10-18, served docs/design on 8791, in-app browser)

- File run, light EN: the sheet shows the document card, the status "Reading the file", the file name, and Stop; no orb canvas in the dialog; the band has one running animation (infinite iterations, 1,200 ms); the box is 129 pt tall. Stop removes the band and leaves no infinite animation running.
- Receipt run, dark RU: the receipt sketch of the clear sample with the band, the status "Читаю чек", the file name, and Stop; no orb canvas.
- Reduce Motion (`motion=reduced`): the band carries `.still`, its computed top is 39.6 px in the 129 pt box (40 percent minus half the band), and it has no animation.

## Not run

VoiceOver over the sheet, Increase Contrast over the receipt sketch, the camera path (the library path is the fixture), and the native run. The full Python suite was not rerun for this change; the nine related suites above cover the records, orb, voice, and privacy boundaries it touches.
