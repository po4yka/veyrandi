# Tasks

## 1. Lead link slice

- [x] 1.1 Observe a failing template test for the lead link, the removed row, the opening action, the count, the Off route, Russian, and the 44 pt rule. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_runs_link.py'` fails on the missing link.
- [x] 1.2 Insert the link in the lead from the session lane, remove the row, add the message (EN and RU) and the style rule; pass the same test, `test_ai_session_workflows.py`, `test_root_mockup_audit_oct14_as.py` (changed on purpose), `test_root_mockup_ai_suggestions.py`, `test_root_mockup_ai_provenance.py`, `test_root_mockup_signature.py`, and the P1 AI classes.

## 2. Acceptance

- [x] 2.1 Update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence. A browser render is not run in this change.
