# Tasks

## 1. Run markup slice

- [x] 1.1 Observe a failing template test: the Text card, receipt, and file runs show a `breathing` or `searching` orb canvas with the status text and Stop, and no `.rec-bar`. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_orb_unify.py'` fails on the missing canvas.
- [x] 1.2 Replace the bar with the orb markup in the run bodies and their CSS; pass the same test.

## 2. Voice listening slice

- [x] 2.1 Observe a failing template test: the listening disc holds a `listening` orb canvas, the `waveform` glyph and `rec-pulse` keyframes are gone, and the level rises after a word and rests when idle. Check: the same module fails on the missing canvas and `recVoiceLevel`.
- [x] 2.2 Add the canvas, the level function, and the word timestamp; remove the glyph and the keyframes; pass the same test.

## 3. Adapter slice

- [x] 3.1 Observe a failing lifecycle check: tint compositing and the level scale in `tools/tests/orb_player_runtime.cjs`. Check: `node tools/tests/orb_player_runtime.cjs` fails on the new assertions.
- [x] 3.2 Add `tint` and `level` to `thinking-orbs-player.js`, select the dialog canvas first in `render()`, re-embed with `python3 tools/embed-thinking-orbs.py --write`; pass the harness and `test_root_mockup_orbs.py`.

## 4. Acceptance

- [x] 4.1 Render the three runs in the browser: light and dark, L and xxL, Reduce Motion on and off; record the observations in the root handoff.
- [x] 4.2 Update the root handoff (dated section with the native input for the level), the mockup catalog row, and the audit plan status; run `python3 tools/run-python-tests.py`, `python3 tools/embed-thinking-orbs.py`, `python3 tools/color_tokens.py --check`, strict validation, and `git diff --check`; record evidence.
