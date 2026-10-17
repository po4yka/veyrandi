# Tasks

## 1. Computed questions slice

- [x] 1.1 Observe a failing template test for the three computed questions, the run they start, hidden mode, the week fallback, Russian, and the anchoring rule. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_suggestions.py'` fails on the missing rows.
- [x] 1.2 Build the questions from the comparison and the scope snapshot, add the messages (EN and RU) and the layout rule; pass the same test, `test_root_mockup_p1.py`, `test_root_mockup_audit_oct14_as.py`, and `test_root_mockup_signature.py`.

## 2. Acceptance

- [x] 2.1 Render the idle page in the browser (light L, hidden mode) and record it; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
