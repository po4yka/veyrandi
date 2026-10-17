# Tasks

## 1. Route facts and Apply motion slice

- [x] 1.1 Observe a failing template test for the route captions, the device orb by readiness, the two chips, the once-drawn check, and the digit markup. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_settings_preview.py'` fails on the old captions and the missing check.
- [x] 1.2 Add the payer table, the device orb, the source chip, the check, and the roll; pass the same test, `test_root_mockup_settings.py` (one caption changed on purpose), and `test_mockup_design_audit_p1.py`.

## 2. Acceptance

- [x] 2.1 Render the AI page and the preview after Apply in the browser (light L) and record them; update the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
