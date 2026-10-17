# Evidence

## Scope

HTML mockups, documentation, and template tests only. Native behavior, Swift tests, Xcode builds, and Simulator gates are not affected. TDD applies to the rendered HTML boards and the root review key; native integration TDD is proposed in the handoff. No provider call, ledger write, or dependency is added.

## Observed red and green

- `./tools/openspec.sh validate add-mockup-shader-effects --strict --no-interactive`: valid before and after implementation.
- Catalog slice. `python3 -m unittest discover -s tools/tests -p 'test_mockup_motion_effects.py'` was written against the artifact and first ran red on the harness contract (an escaped bracket in a Node regex, a trailing dash in the beat id slug "band at 40 %", and finished fill-forwards animations counted as running); each was corrected in the artifact or the probe, and the module then passed (6 tests). `test_design_index*.py` (79 tests) ran green after the registration; the motion board test needed the new key-table text; `test_mockup_design_audit_p2.py` passed with the catalog in its artifact list (the caption token `--cap` was corrected first). No red was observed for the index tests before the registration: the registration was done before the first run.
- Root slice. `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_shaderfx.py'` first ran red on all seven tests (no key, no panel, no `moFlippedEnvelopes`, no frost, no lens). After the patch six passed and the lens test failed because day 20 draws no column; the lens now centers on the day slot from the chart model, and a duplicate identifier found by the next run was renamed. The module then passed (7 tests, about 14 s).
- Related suites after the root patch, all green: `test_matrix_privacy` (2), `test_root_mockup_security` (4), `test_root_mockup_budget` (7), `test_budget_workflows` (27), `test_root_mockup_cashflow` (15), `test_root_mockup_audit_oct14_ot` (30), `test_mockup_glass_review` (12), `test_root_mockup_orbs` (4), `test_mockup_design_audit_p2` (32), `test_design_index*` (79).
- `python3 tools/run-python-tests.py` (2,987 tests): one failure, `test_root_mockup_signature.SoftContinuityMotionTests.test_no_gradient_no_mask_and_no_fading_band_in_the_motion`, because the grain mask CSS sat inside the soft-continuity block that the test scans. The shader CSS region was moved above that banner (it is its own gated region); `test_root_mockup_signature` (150) and `test_root_mockup_shaderfx` (7) then passed, and the rerun of `python3 tools/run-python-tests.py` passed: 2,987 tests in 187 workers, 0 failed workers, 0 import errors (the earlier `test_verify_project` failure of this checkout no longer appears; another session had refreshed the Xcode project).
- Gates: `python3 tools/color_tokens.py --check --gate` exit 0 with the new target; `token-matrix.py` on `motion-effects.html` and `root-screens.html`: 0 failures; `python3 tools/embed-thinking-orbs.py` green; `git diff --check` clean.

## Browser inspection (2026-10-17, served docs/design on 8791, in-app browser)

- Catalog at 1500 by 1100, light EN full motion and dark RU `motion=reduced`, `frame=1`: four groups with a live board and three beats each; the frost beat at 0.5 shows the blur and the grain; the lens beats show the circle with the magnified columns; in the reduced state `document.getAnimations()` is empty after every trigger, the band stands at 40 % (60.8 px of 152), and no lens appears. The address keeps `frame=1`.
- Live triggers in full motion: Show amounts starts two animations (filter blur(6px) to none, grain opacity to 0) and the grain element is gone at the end; Start recognition starts one infinite band animation that the Finish outcome cancels; Save over the limit starts two clip-path animations (the lead bar and the row bar).
- Root with `shaderfx=on`, Overview light EN: hide then show pauses at 70 ms with the lead at blur(1.57px) under the grain (screenshot inspected: figures and chart readable through the frost); after the animations finish the lead has no filter and no grain; the render audit finds 0 issues (19 targets). The lens with a pointer down on day 14: the circle with the magnified columns is drawn; 0 audit findings; release removes it.
- Root with `shaderfx=on`, Planning dark RU: a simulated flip of Transport and Eating out plays two bleed animations of 350 ms on their over segments; a second render without a flip plays none.

## Not run

Native timing, energy, and the Metal functions themselves; VoiceOver; iPad pointer and keyboard paths for the lens; the receipt surface for the sweep (catalog only by decision); Increase Contrast with the grain; a real browser recording (no approved dependency).
