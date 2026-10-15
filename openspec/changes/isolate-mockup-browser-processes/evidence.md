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

## Denied cleanup correction

Root `audit-followup-final-main/.local-output/current-main-check.log` ended with three browser errors: two 120-second timeouts whose cleanup raised `PermissionError` at `os.killpg`, and one Chrome exit 2. The cleanup exceptions replaced the original timeouts, skipped launcher reaping/pipe closure, and produced still-running subprocess and unclosed-file ResourceWarnings. The exact OS reason for group denial and initial render timeouts/exit 2 remains unproven.

The fresh `browser-final-fix` candidate uses real owned child processes with an explicit denied-group-signal seam. `python3 -m unittest discover -s tools/tests -p test_chrome_cleanup_failures.py -v` first failed three methods with five assertions in .591 seconds: wrong original failure type, unreaped launcher, open pipes and hidden cleanup cause. The fixture cleans up only its own synthetic processes after each red.

The helper now always finishes directly owned launcher cleanup and pipe closure, even if group signaling fails. Original timeout/nonzero-exit errors retain the cleanup denial as their explicit cause. Cleanup denial after otherwise successful execution remains a failure. It does not claim denied descendant cleanup succeeded. No browser retry, timeout change, assertion reduction or unrelated-process cleanup is added.

Observed green:
- Same new regression command: three methods pass in .400 seconds (`cleanup-denied-green.log`).
- `python3 -m unittest discover -s tools/tests -p test_chrome_profile_isolation.py -v`: five methods pass in 1.366 seconds (`cleanup-ownership-green.log`), including actual descendant termination and unrelated process survival on the normal timeout path.
- The three original browser methods pass unchanged sequentially before the helper correction in 33.278 seconds (`browser-original-three.log`), then again after it in 119.046 seconds (`browser-fixed-three.log`). No retries or assertion changes. The latter eight actual launches all returned zero, with durations 12.977–17.117 seconds; captured stderr includes display/GPU warnings. Both per-launch JSONL files remain candidate artifacts. These serial passes do not establish the initial failure cause or a complete full-check pass.

Strict OpenSpec and diff/patch checks pass. The full current Main gate remains Root-owned and pending for the integrated correction. No compiler, device or parent-index action was performed.
