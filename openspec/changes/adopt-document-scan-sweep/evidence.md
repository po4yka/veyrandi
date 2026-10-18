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


## Motion token correction (2026-10-18)

The scan loop's literal duration and curve are now `--mo-dur-scan: 1.2s` and `--mo-ease-scan: linear`, read through the existing motion-token helpers. This preserves the 1,200 ms linear infinite loop and the static Reduce Motion state. No native code changed. The AI settings preview's one-shot Saved check state is unchanged.

- Observed RED before the source edit: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file` exited 1 (1 test, 1 failure, 0.034 s). The original guard found `duration: 1200` in `recSweepMount`.
- Observed GREEN: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file test_root_mockup_signature.SoftContinuityMotionTests.test_the_tokens_are_defined_once_and_nothing_but_the_selection_curve_overshoots test_root_mockup_signature.SoftContinuityMotionTests.test_the_scan_sweep_uses_the_canonical_duration_and_curve` exited 0 (3 tests, 0.641 s). The exact inventory includes the two scan tokens; the new Node boundary test runs the actual mount and reads 1,200 ms, linear, infinite iterations, and registration in `MO.running`.
- Observed related GREEN: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_document_sweep test_root_mockup_orb_unify test_root_mockup_orbs test_root_mockup_ai_settings_preview` exited 0 (16 tests, 71.479 s). These are Node/static checks, including the static Reduce Motion markup and the one-shot Saved checks; they are not browser or native evidence.
- A new normal/xxL pinned-Chrome render check is prepared separately for the parent's gated run. It has not run at this point. The earlier browser inspection above remains historical evidence; no new visual, temporal, or native acceptance is claimed.

The corrected helper then runs under native123's real gate in `.local-output/overview/native122-scan-render.5litiamf` with one pinned Chrome launch. All four cases pass: L/xxL with full/reduced motion, the actual Add → File → Invoice run, unchanged900ms completion timer, 1,200ms linear infinite sweep, and static40percent Reduce Motion. Reading the file, Stop, sheet containment and horizontal bounds pass. Parent inspects the complete `scan-contact.png`: the status, document and Stop stay visible at both text sizes, the full-motion band is on the document, and the reduced-motion band is static inside it. Source SHA-256 remains `4ce833787c187f332f30591c80f0ab46e18d3d0787742c501ecd67ccdd391821`. This is mockup DOM and rendered-frame evidence, not temporal-motion quality or native acceptance. The earlier helper attempt failed on a Python import before Chrome; that harness path was fixed without changing the source.
