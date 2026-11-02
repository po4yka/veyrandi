# Evidence

## Acceptance reopened: motion token regression (2026-10-18)

Task 2.2 is reopened. The earlier focused acceptance did not cover the global motion-literal gate. On Main `1ec06919`, `PYTHONPATH=tools/tests python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file` ran one test and failed: the scan mount contains `duration: 1200`. Its curve is also an inline `linear` literal. The approved 1.2 s linear processing cycle remains required. The follow-up centralizes these values and adds a real browser regression. At reopening, no green result was available.

- Contract: strict validation passed before implementation.
- Browser red: `PYTHONPATH=tools/tests python3 -m unittest test_root_mockup_document_sweep.DocumentSweepTests.test_browser_sweep_reads_tokens_and_stops_with_the_run` failed one test. The default real animation was 1200 ms/linear; changing CSS to 2400 ms/ease-in-out still produced 1200 ms/linear. Stop cancellation already passed.
- Green: `PYTHONPATH=tools/tests python3 -m unittest test_root_mockup_document_sweep test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file test_root_mockup_signature.SoftContinuityMotionTests.test_the_tokens_are_defined_once_and_nothing_but_the_selection_curve_overshoots test_root_mockup_signature.SoftContinuityMotionTests.test_the_motion_code_reads_only_tokens` passed 10 tests in 17.178 seconds. The mount now reads the two processing tokens; the existing transition token guard is unchanged. Actual browser checks also require no script errors, cancellation on Stop and zero sweep animations with Reduce Motion.
- Visual evidence: `.local-output/motion-token-review/pending-run/{normal-full,larger-full,normal-reduced,larger-reduced}.{png,json}`. All four retain `phase=run`, no script errors and no render-audit findings. Full motion has one 1200 ms linear infinite animation, paused at 400 ms for capture; reduced motion has no animation and the static band. The parent inspected all four original images. A first capture at 2500 ms showed the completed review and is not run-state evidence; the accepted capture uses 850 ms, before the example's 900 ms result.
- Independent Preserve review: round 1 checked source and public-boundary tests; round 2 inspected all four original run-state images and JSON. No actionable finding. Applicable visual criteria and motion scored 4/5 for preservation. These scores do not claim redesign, native acceptance, measured smoothness, or offscreen/background lifecycle verification.
- Full source check: `build-gate -- mise exec -- ./tools/check.sh` ended with exit 1 on 2026-10-18. It ran 3131 Python tests in 196 workers with three failed workers and no import errors. The calendar motion-token equality test exposed two missing mirrored processing tokens. The optional-field class setup and cumulative-refund cross-currency test each reached the unchanged 3000 ms Node VM timeout. Swift package checks were not reached. These are retained failures; final acceptance remains open. No Swift or dependency changed.
- Calendar correction: the existing complete shared-token assertion now passes with the two processing values mirrored in the standalone calendar. The document module, three literal/token guards and calendar equality test passed 11 tests in 24.178 seconds. Strict validation and `git diff --check` passed.
- Calendar visual comparison: `.local-output/motion-token-review/calendar/{before,after}-{L,xxL}.{png,json}`. Before/after PNG SHA-256 values are identical at each size. All four browser reports have no script errors or render-audit findings; the parent inspected both after images. These unused calendar values change no rendered pixel.
- Timeout follow-up: the unchanged optional-field class and exact cumulative-refund cross-currency method passed together, six tests in 24.261 seconds. This focused pass does not establish the cause of the earlier VM timeouts or erase the full-check failure. No timeout, assertion or runtime code changed; a new full check follows the calendar source correction.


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


## Earlier Overview-branch motion token correction (2026-10-18)

This section records the earlier Overview-branch candidate and its source hash. Its `--mo-dur-scan` name is historical; the merged source uses Main’s `--mo-scan-cycle` processing token and preserves the five transition durations. The recorded checks below do not qualify the later merged native composition.

The scan loop's literal duration and curve are now `--mo-dur-scan: 1.2s` and `--mo-ease-scan: linear`, read through the existing motion-token helpers. This preserves the 1,200 ms linear infinite loop and the static Reduce Motion state. No native code changed. The AI settings preview's one-shot Saved check state is unchanged.

- Observed RED before the source edit: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file` exited 1 (1 test, 1 failure, 0.034 s). The original guard found `duration: 1200` in `recSweepMount`.
- Observed GREEN: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file test_root_mockup_signature.SoftContinuityMotionTests.test_the_tokens_are_defined_once_and_nothing_but_the_selection_curve_overshoots test_root_mockup_signature.SoftContinuityMotionTests.test_the_scan_sweep_uses_the_canonical_duration_and_curve` exited 0 (3 tests, 0.641 s). The exact inventory includes the two scan tokens; the new Node boundary test runs the actual mount and reads 1,200 ms, linear, infinite iterations, and registration in `MO.running`.
- Observed related GREEN: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_document_sweep test_root_mockup_orb_unify test_root_mockup_orbs test_root_mockup_ai_settings_preview` exited 0 (16 tests, 71.479 s). These are Node/static checks, including the static Reduce Motion markup and the one-shot Saved checks; they are not browser or native evidence.
- A new normal/xxL pinned-Chrome render check is prepared separately for the parent's gated run. It has not run at this point. The earlier browser inspection above remains historical evidence; no new visual, temporal, or native acceptance is claimed.

The corrected helper then runs under native123's real gate in `.local-output/overview/native122-scan-render.5litiamf` with one pinned Chrome launch. All four cases pass: L/xxL with full/reduced motion, the actual Add → File → Invoice run, unchanged900ms completion timer, 1,200ms linear infinite sweep, and static40percent Reduce Motion. Reading the file, Stop, sheet containment and horizontal bounds pass. Parent inspects the complete `scan-contact.png`: the status, document and Stop stay visible at both text sizes, the full-motion band is on the document, and the reduced-motion band is static inside it. Source SHA-256 remains `4ce833787c187f332f30591c80f0ab46e18d3d0787742c501ecd67ccdd391821`. This is mockup DOM and rendered-frame evidence, not temporal-motion quality or native acceptance. The earlier helper attempt failed on a Python import before Chrome; that harness path was fixed without changing the source.

## Main isolated correction source gate

Full isolated source check `build-gate -- mise exec -- ./tools/check.sh` passed on 2026-10-18: 3131 Python tests in 196 workers, zero failures/import errors; 2760 Swift tests across eight bundles; production coverage 94.05% (39142/41620) against 94.02%. Outcome `.local-output/motion-token-final-source-check/outcome.json` records exit0 and unchanged HEAD/file-content manifests. This checks the correction composition at HEAD `1ec0691973c6dc5212cdfef734e63764b2871de6`; it does not claim the later typed-route native composition or a native UI pass. The optional/refund fixture evaluation split is included; its earlier single-action timeout remains recorded in its own evidence.

## Merged processing-token reconciliation (2026-10-18)

The merged source uses only `--mo-scan-cycle:1.2s` for the processing period and keeps the five transition duration tokens. The earlier Overview-branch candidate and Main source checks above retain their original source and acceptance limits.

- `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_signature.SoftContinuityMotionTests.test_the_tokens_are_defined_once_and_nothing_but_the_selection_curve_overshoots test_root_mockup_signature.SoftContinuityMotionTests.test_the_scan_sweep_uses_the_canonical_duration_and_curve test_root_mockup_signature.SoftContinuityMotionTests.test_no_literal_curve_or_time_is_left_in_any_motion_of_the_file` passed: three tests.
- `mise exec -- python3 -m unittest discover -s tools/tests -p test_root_mockup_document_sweep.py` passed: all seven tests, including the pinned-browser default/override token, cancellation and Reduce Motion cases. These checks do not establish native or temporal-motion acceptance; no new four-case visual review or full repository check is claimed.
