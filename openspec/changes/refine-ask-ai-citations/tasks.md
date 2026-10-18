# Tasks

## 1. Citation chips and the strip move

- [x] 1.1 Observe a failing template test for the card without a strip, the strip in the category Evidence, the chip, the inline rows, the reset, hidden mode, and Russian. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_citations.py'` fails on the missing `aie-cite` action.
- [x] 1.2 Remove the strip from the card, add the chip, the toggle, the rows, the state, and the message (EN and RU); pass the new test.
- [x] 1.3 Change the expectations that the new behavior replaces on purpose (the citation action, the visible number, the hidden-mode track), and run the related modules.

## 2. Acceptance

- [x] 2.1 Update the root handoff with a dated section and the native candidate; run strict validation and `git diff --check`; record evidence.
- [ ] 2.2 Render the answer in a browser (normal and larger text, light and dark) and record the result. Not run in this change: no browser was available.
