# Tasks

## 1. Progress line slice

- [x] 1.1 Observe a failing template test for the accumulating line (cloud, device, extra claim, hidden mode, empty scope, Russian) and the Draft tag handover. Check: `python3 -m unittest discover -s tools/tests -p 'test_root_mockup_ai_phase_line.py'` fails on the old single-count line.
- [x] 1.2 Add `aitLine`, `aitCheckCount`, `anAmounts`, and the two messages (EN and RU); pass the same test.
- [x] 1.3 Update the two expectations of the past-tense first part (P1 hold pace test and the signature progress row test).

## 2. Acceptance

- [x] 2.1 Run `test_root_mockup_audit_oct14_as.py`, `test_root_mockup_ai_provenance.py`, `test_root_mockup_signature.py`, and the P1 `AiTrust` and `AiEvidence` classes.
- [x] 2.2 Add the dated section to the root handoff with the native candidate; run strict validation and `git diff --check`; record evidence.
