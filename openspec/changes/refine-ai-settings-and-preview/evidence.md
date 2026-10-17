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
