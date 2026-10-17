# Tasks

## 1. AI mark slice

- [x] 1.1 Observe a failing template test for the orb mark in the toolbar and the Settings rows, the route glyphs on the data-path lines, and the sparkle-free source; and a failing lifecycle check for the one-frame helper. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_mark.py'` and `node tools/tests/orb_player_runtime.cjs` fail.
- [x] 1.2 Add the mark helper to the adapter and re-embed, add the mark markup and the route glyphs, remove the sparkle; pass the same checks and `test_root_mockup_orbs.py`.

## 2. Acceptance

- [x] 2.1 Render the toolbar and the Settings row in the browser and record them; add the owner decision line to DESIGN.md section 7; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
