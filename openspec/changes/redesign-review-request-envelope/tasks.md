# Tasks

## 1. Envelope slice

- [x] 1.1 Observe a failing template test for the envelope (position, sentence, columns, counts, fill, hidden mode, Russian). Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_review_envelope.py'` fails on the missing envelope.
- [x] 1.2 Add the envelope, its message (EN and RU), and its styles; pass the same test and `test_root_mockup_p1.py`.

## 2. Acceptance

- [x] 2.1 Render the review in the browser (light L) and record it; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
