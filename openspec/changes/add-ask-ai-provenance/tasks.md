# Tasks

## 1. Provenance footer slice

- [x] 1.1 Observe a failing template test for the footer (text, role, order, draw once, hidden mode, corrected, cloud, empty, Russian). Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_provenance.py'` fails on the missing footer.
- [x] 1.2 Add the footer, its two messages (EN and RU), and its styles; pass the same test and `test_root_mockup_p1.py` plus `test_root_mockup_audit_oct14_as.py`.

## 2. Acceptance

- [x] 2.1 Render the answer in the browser (light L) and record the footer; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
