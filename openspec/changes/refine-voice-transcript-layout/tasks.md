# Tasks

## 1. Transcript layout slice

- [x] 1.1 Observe a failing template test for the header row, the one caption, the missing Change route, the Text card, the question mode, hidden mode, and Russian. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_voice_transcript.py'` fails on the missing header row.
- [x] 1.2 Add the header row, the path caption split, the styles, and the RU label; pass the same test and the neighbor Voice modules.

## 2. Acceptance

- [x] 2.1 Update the root handoff with the native candidate and the unrun checks; run strict validation and `git diff --check`; record evidence.
- [ ] 2.2 Render the transcript phase in a browser (light L, EN and RU, larger text) and record the result. Not run: no browser was available in the authoring session.
