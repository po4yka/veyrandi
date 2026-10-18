# Tasks

## 1. Summary sentence slice

- [x] 1.1 Observe a failing template test for the sentence, the chip, the long form, the mixed and income cases, the decision case, hidden mode, Russian, and the quote fill. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_review_summary.py'` fails on the old header.
- [x] 1.2 Add `recReviewSummary`, the messages (EN and RU), and the styles; pass the same test.
- [x] 1.3 Change the expectations of `test_root_mockup_records.py` that read the old header, on purpose, and run the focused records tests.

## 2. Acceptance

- [x] 2.1 Run the neighbor modules (voice stage, voice transcript, taste records, audit Oct 14), update the root handoff with the native candidate, run strict validation and `git diff --check`, and record evidence.
- [ ] 2.2 Render the review in a browser (EN and RU, light and dark, xxL) and record it. Not run: no browser was available in the session that made this change.
