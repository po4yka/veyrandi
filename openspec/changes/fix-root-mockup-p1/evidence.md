# Evidence

Production TDD is not applicable: this change repairs an offline design artifact.
Artifact regression tests use URL, template, and dispatched-event boundaries.
Browser render and native interaction checks are unrun.

## URL repair

- Red: `python3 -m unittest discover -s tools/tests -p test_root_mockup_security.py`: four expected failures (markup insertion, inherited keys, invalid mode, and unescaped metadata).
- Green: `python3 -m unittest tools.tests.test_root_mockup_security -v`: four passed after integration.
- Strict planning validation: `./tools/openspec.sh validate fix-root-mockup-p1 --strict --no-interactive`: passed.
- The original budget-chart edits were committed by concurrent work as `3a73726`; they remain intact.
- Scoped source review: `autoreview --mode local --no-web-search` in the isolated staged snapshot passed with no accepted findings at its default P0 threshold.

## Ledger repair

- Red: `python3 -m unittest tools.tests.test_root_mockup_data -v`: two expected failures because no common actual ledger existed.
- Green: `python3 -m unittest tools.tests.test_root_mockup_security tools.tests.test_root_mockup_data -v`: six passed after integration.
- Independent Decimal expectations: 23 records, income 3410.00, expense 1378.22; expenses on 22–24 September and the current week are both 137.97.
- The user's budget fixture and pace chart remain unchanged.
- Scoped source review: `autoreview --mode local --no-web-search` passed on the isolated staged snapshot with no accepted findings at the default P0 threshold.
