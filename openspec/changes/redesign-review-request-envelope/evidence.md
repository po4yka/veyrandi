# Evidence

Commands ran from the repository root on 2026-10-17.

## Slice 1: the data envelope

Test: `tools/tests/test_root_mockup_review_envelope.py` (2 tests).

- Red (before the edit): both tests errored on the missing `.ait-env` (`'NoneType' object is not subscriptable`).
- One test correction (not a weakened assertion): the Node harness has no child combinator in selectors, so the ledger columns are read through `children`.
- Green: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_review_envelope.py'`: `Ran 2 tests, OK`.
- `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_p1.py' -k Review -k review -k sent`: `OK`. Full module: first `Ran 551 tests, FAILED (failures=1)`: `test_the_whole_surface_is_russian` found two English domain names in the Sent column (the envelope passed them without translation); after the one-line fix the test passes alone (`-k whole_surface_is_russian`: `OK`) and the envelope module stays green.

## Gates

- `./tools/openspec.sh validate redesign-review-request-envelope --strict --no-interactive`: valid.
- `git diff --check` on this change's files: clean.
- No color token changed; the bar uses the fact bar tokens.

## Browser (served `docs/design` on port 8791, 520 by 1000 CSS px, `frame=1`, Slate, EN, light L)

- The review of a question on the OpenAI key route opens with the envelope: the sentence, the two columns, and the bar at 21.4 percent; the envelope is 423 pt high and the Where it goes group follows.
- Not run: RU, dark, xxL, VoiceOver, native.

## Native

TDD for native code is not applicable: no Swift source changes.
