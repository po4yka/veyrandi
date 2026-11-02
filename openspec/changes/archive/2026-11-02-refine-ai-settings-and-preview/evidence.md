# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: route facts and the Apply motion

Test: `tools/tests/test_root_mockup_ai_settings_preview.py` (2 tests).

- Red (before the edit): the OpenAI row read "OpenAI receives the selected data. You pay with your API account." and the preview sentence had one chip.
- Two test corrections after the first green attempt (not weakened assertions): the one-package preview already shows the projected totals, so Apply confirms the same figures and the roll is exercised on the helper directly; the digit class in the embedded script needed a double escape.
- Green: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_settings_preview.py'`: `Ran 2 tests, OK`.
- Modules: `test_root_mockup_settings.py` `Ran 92 tests, OK`; `test_mockup_design_audit_p1.py` `Ran 22 tests, OK`; `test_root_mockup_audit_oct14_as.py` `Ran 28 tests, OK`; `test_root_mockup_p1.py`: the full run reported six `IpadTests` failures while other sessions were writing the shared mockup; rerun alone, `-k IpadTests`: `Ran 54 tests in 217.189s, OK`. No test of this change touches the iPad lane.

## Follow-up after the full suite

- `test_root_mockup_audit_r2_flows_entry.py` (`AiPreviewSentenceTests`): the source chip's glyph markup added whitespace to the sentence text, and the Russian pattern quoted a chip. Fix: the source chip is inserted without the whitespace between its tags, and the Russian pattern reads «из категории {source} в {chip}»; the Russian expectation of the test changed on purpose. `Ran 36 tests, OK`.
- `test_root_mockup_p1.py` (`P1HygieneTests`): the apply handler was wrapped a second time under the same key. Fix: the roll runs inside the existing handler. `-k action_handler_keys`: `OK`.
- `test_mockup_design_audit_p1.py` `Ran 22 tests, OK`; `test_root_mockup_ai_settings_preview.py` `OK`.

## Gates

- `./tools/openspec.sh validate refine-ai-settings-and-preview --strict --no-interactive`: valid.
- `git diff --check` on this change's files: clean.
- No color token changed.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- The AI analysis page: the device row with the breathing orb and the caption "Apple on-device model. No network. Availability depends on the device."; the ChatGPT plan, OpenAI, Anthropic, and OpenRouter rows with their two facts. The preview: two chips in the sentence; after Apply the first result row has the classes `an-pv-res saved draw` and reads Saved.
- Not run: RU, dark, xxL, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes.

## Reopened Apply replay regression (2026-10-17)

The current55ea223b integration reproduces a false green in task1.2. The unchanged `AiSettingsPreviewTests.test_preview_shows_both_chips_and_apply_draws_the_check_once` fails in1.125s: a second render still returns draw=true instead of false (`.local-output/overview/native87-preview-red.log`). The artifact reads result.drawn but never writes it. Task1.2 is reopened until the original tests pass. The bounded fix consumes that result flag only after all successful rows are generated, preserving the first render and each row. This is a mockup integration correction required by the ordinary source gate; no native AI capability or layout change is claimed.


## Apply replay requalification (2026-10-17)

The correction adds one result-state assignment after all preview rows are generated. Each saved row keeps the first render's `draw` class; subsequent renders consume no further animation. No test, financial value, layout or motion duration changed.

- Original red: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_ai_settings_preview.AiSettingsPreviewTests.test_preview_shows_both_chips_and_apply_draws_the_check_once` failed in 1.125 seconds because the second render still had `draw=true`. Log: `.local-output/overview/native87-preview-red.log`.
- Original module green: `test_root_mockup_ai_settings_preview` passed both tests in 0.707 seconds with the unchanged draw-once assertion. Log: `.local-output/overview/native87-preview-green.log`.
- Related regression run: `PYTHONPATH=tools/tests mise exec -- python3 -m unittest test_root_mockup_ai_settings_preview test_root_mockup_settings test_mockup_design_audit_p1` passed 116 tests in 67.845 seconds with exit 0. Log: `.local-output/overview/native87-preview-related.log`.
- Real browser: `python3 .local-output/overview/native87-browser-proof.py` used pinned Chrome 155.0.8059.79, private profiles and exactly four launches in the corrected batch. It loaded actual ignored HTML copies and activated the real `ai`, `ai-example-move` and `an-ai-apply` DOM actions at L and xxL, light EN Slate. Original copies returned first/next `draw=[true]/[true]`; patched copies returned `[true]/[false]`. Every case retained two chips, one Saved check and the same exact totals, €190.35 and €52.75. All Chrome exits were zero; uncaught errors, bad values and horizontal-overflow lists were empty. App width/scroll width stayed 440/440 and dialog width/scroll width 424/424.
- Browser artifacts: `.local-output/overview/native87-browser-proof-corrected.1792265580605084000/` retains metadata, all four command records, full stdout/stderr, compact results and static PNGs. Parent inspection of `patched-L/static.png` and `patched-xxL/static.png` found complete readable Saved/check/totals/Done content. The actual original source SHA256 is `3685065c213a4407d245d58295877517ec21656f3375cf5f0f137c0263133fab`; the one-line patched source SHA256 is `bf597e7630ef16f988cfd0ad453efd4d580b3187f86d7bdf9352b9121431e0c1`. The proposed patch SHA256 is `a7010196190fcd5fce545b705d1fa425cced57b542852fb673b277e9db91f03b`.
- Probe limitation: the earlier `.local-output/overview/native87-browser-proof.1792265529843987000/original-L/` launch failed before the scenario. Its unnecessary base tag caused a file-origin History `replaceState` error. The corrected batch removed that probe-only tag; the original failed outputs remain available and establish no product result.

`./tools/openspec.sh validate refine-ai-settings-and-preview --strict --no-interactive` passed; the scoped `git diff --check` was clean. Task 1.2 is complete again on this bounded observed evidence. This does not qualify native AI, animation timing or motion quality. RU, dark and assistive-technology rendering were not exercised by this correction.
