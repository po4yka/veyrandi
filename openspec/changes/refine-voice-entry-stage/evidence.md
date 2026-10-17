# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: the stage, the captions, the heard marks, the count

Test: `tools/tests/test_root_mockup_voice_stage.py` (2 tests).

- Red (before the edit): the disc was a `BUTTON` with the `rec-voice-start` action, the caption read "Tap to start", no marks, and the dock read "Analyze" after Stop.
- Green: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_voice_stage.py'`: `Ran 2 tests in 14.062s, OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_orb_unify.py'`: `OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_records.py'`: `Ran 454 tests in 910.258s, OK`.

## Gates

- `./tools/openspec.sh validate refine-voice-entry-stage --strict --no-interactive`: valid.
- `git diff --check` on this change's files: clean.
- No color token changed; the marks use the `--fill` token.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- Idle: the microphone stage with "Say what you paid, when, and how much" and Start in the dock. Listening after four words: the orb in the stage, the 13 pt timer, "Coffee 4.00 today, lunch" with 4.00 and today marked. After Stop: "Analyze · 1 heard" in the dock.
- Not run: RU, dark, xxL, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes.
