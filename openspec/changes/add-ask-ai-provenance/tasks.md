# Tasks

## 1. Provenance footer slice

- [x] 1.1 Observe a failing template test for the footer (text, role, order, draw once, hidden mode, corrected, cloud, empty, Russian). Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'` fails on the missing footer.
- [x] 1.2 Add the footer, its two messages (EN and RU), and its styles; pass the same test and `test_root_mockup_p1.py` plus `test_root_mockup_audit_oct14_as.py`.

## 2. Acceptance

- [x] 2.1 Render the answer in the browser (light L) and record the footer; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.

## 3. Rendering regression

- [x] 3.1 Observe the history result mismatch, move animation state outside the result, and verify static later renders across privacy and language changes.
- [x] 3.2 Verify history restore, render the answer at normal and larger text, and run the repository check gate.
