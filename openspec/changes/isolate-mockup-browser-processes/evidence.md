# Evidence

Base: `571e1a012e626d304d8d955c1cb73a3b9ed793e9`. Candidate is an archive only, not an independent Git checkout. No parent index, live source, device or compiler action was changed.

## Red

`python3 -m unittest discover -s tools/tests -p test_chrome_profile_isolation.py`: 2 tests, 1 expected failure: shared single-page renderer launches without an owned profile. `.local-chrome-red.log`.

## Green

Same profile assertion passes through the central process helper. 5 ownership/lifetime tests passed (`.local-chrome-green-2.log`): actual synthetic timeout kills owned descendants, unrelated session survives, nonzero exit fails without retry. Combined non-compiler tool regression: 47 tests passed (`.local-tools-final-green.log`).

Both OpenSpec changes passed strict validation before production edits.

## Remaining acceptance

Actual Chrome geometry and the complete parallel Python suite are not run here. Root must run the existing browser failures and `tools/run-python-tests.py` in the integration clone; no native UI or full gate acceptance is claimed.

## Root integrated browser acceptance

- In the isolated Main integration, `build-gate -- mise exec -- ./tools/check.sh` reached and passed its complete `python3 tools/run-python-tests.py` stage: 2,634 tests in 165 worker batches, zero failed workers, zero import errors. This includes actual headless Chrome geometry and all four previously failed methods. No retry or increased timeout was added.
- The same run continues into package compilation; the full check result is separate from the completed Python stage. Log: `.local-output/native-inventory/audit-followup-native/.local-output/integrated-check.log`. Chrome changes do not modify Swift or native UI.
