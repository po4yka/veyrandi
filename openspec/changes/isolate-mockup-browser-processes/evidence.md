# Evidence

## Cross-process capacity follow-up

Candidate base: `4fa49d4681dfeb60dd2511c6fc7de7563e514a9a`, including the existing denied-cleanup correction. The candidate is an isolated archive at `browser-render-capacity`; Main, frozen final-main, Git indexes and devices are unchanged. Strict OpenSpec validation of the capacity scenarios passed before production edits.

Actual RED: `python3 -m unittest discover -s tools/tests -p test_chrome_capacity.py` ran one test in 1.586 seconds and failed `maximum <= 4`: eight independent helper processes started eight simultaneous synthetic render children. Every original call had a separate profile and the active count returned to zero. This is actual process-boundary contract evidence, not actual Chrome or a claim about the operating-system timeout cause.

The lease implementation holds one of four private per-user POSIX lock slots through the existing owned launch and cleanup. Both lease waits and browser execution consume one original monotonic deadline. Waiting timeout is explicit and launches no browser. Genuine browser timeout/exit and cleanup-denial failure semantics remain unchanged; no browser retry, larger timeout or filtered assertion was added. Existing mocked profile tests use isolated lease directories and a fixed test clock so their original exact timeout assertions remain unchanged; the new real-clock regression proves waiting reduces the browser budget.

Additional concurrent captures exposed an intermittent fresh-slot `openat` ENOENT during simultaneous creation. The initializer now uses a deadline-bounded lock on the verified directory descriptor, released before render-slot competition. The failure is retained in `.local-output/concurrency-diagnosis.log`; after the correction, five independent captures each observed peak four and active zero (`concurrency-serialized.log`). These are diagnostic captures after a source change, not retries around a failing browser call.

Focused GREEN: `PYTHONPATH=tools/tests python3 -m unittest test_chrome_capacity test_chrome_profile_isolation test_chrome_cleanup_failures test_mockup_css_scan test_analysis_compiler test_analysis_platforms test_analysis_scope test_xcode_workers` passed 68 tests in 12.553 seconds. Actual processes cover eight competing calls, initialization/slot timeout without launch, consumed browser budget, success/nonzero exit/timeout/spawn-error/denied-cleanup release, persistent inode identity, symlink/hardlink/private-permission/owner refusal and untouched unrelated profiles. Existing ownership, cleanup and bounded-scan assertions remain. Log: `.local-output/focused-green.log`.

All four unchanged browser methods from Root's failing check passed once, sequentially, using actual Chrome and this helper. Their original assertions and per-call timeout values are unchanged. Exact names, outcomes and elapsed times are in `.local-output/actual-chrome-results.json`; complete per-method logs are `actual-chrome-1.log` through `actual-chrome-4.log`. Elapsed times: 5.664, 28.596, 5.264 and 2.655 seconds. No full parallel suite is claimed.

Independent A read-only source review found no actionable correctness, deadlock or unsafe-path defect. A ran no tests or browser; the above results remain separate observed evidence. The confirmed defect is unbounded capacity across adopting runners. Older helper versions and other applications do not honor these slots. Neither these tests nor the serial Chrome passes establish the cause or cure of the observed OS timeout/killpg denial. Root must run the complete parallel check after integration; existing OS cleanup denial still fails explicitly and does not claim successful descendant cleanup.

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


## Current Main terminal acceptance

Root `audit-followup-final-main/.local-output/current-main-check-4.log` completed with exit 0: 2,705 Python tests / 170 worker batches, zero failed workers or import errors; all eight Swift bundles passed 2,664 methods / 542 suites, zero issues (Typography 7/1, Shell 193/41, Persistence 177/85, UI 41/9, Integrations 275/45, Core 1710/285, Calculations 68/17, Application 193/59). Production line coverage is 93.87% (37,155/39,583), meeting the unchanged 93.08% floor. Root compared 1,418 tracked compiler/resource inputs against current Main: no content difference except semantically equal catalog JSON key order. The fresh Main history scan covered 1,621 commits with zero leaks. These terminal observations supersede earlier pending full-check status; earlier failed commands remain failed evidence.

Main `0685743f` integrates the checked four-slot capacity helper over the existing original-error/owned-resource cleanup correction. The full parallel Python stage now passes through the adopting helpers with original geometry assertions and unchanged per-call deadlines. The earlier serial Chrome and real cross-process lease evidence remain bounded proof of those boundaries, not an explanation for every prior operating-system timeout or denied group signal. Tasks 2.4 and 3.5 are complete. No unrelated process was terminated, no retry or timeout increase was added, and native semantic acceptance is separate.

Root current strict OpenSpec validation passed 91/91 changes. A foreign orphaned ignored `rebuild-color-system/__pycache__/candidate-generator.cpython-315.pyc` was preserved under `.local-output/native-inventory/archived-openspec-cache`; no file was deleted and that preservation made no Git changes. This is validation hygiene, not feature acceptance.


## Subsequent composition and terminal follow-up

The completed fullcheck4 and bounded native results above accept their captured source and remain valid historical positives. The later complete 1,365-file semantic run reported six unused imports. Main commit `8a3365282678a6f0d268b82581e9bb7e80afc8be` removes those imports. The separate connector Host/replay correction is committed as `5aaed40614184a99bb44db58e7755cb379ebe274`. Root verified the other 1,357 Swift files byte-identical; the documented changed-since-15e8 scope selected exactly eight existing Swift files.

Changed semantic session 75704 completed with exit 0: fresh full compilation/compiler coverage 1,365, exactly eight iOS semantic inputs, four two-file all-rules groups with zero violations, and verifier success. That result was a scoped eight-file pass. Full retry session 93969 was interrupted before completion and has no full-run acceptance. Fullcheck session 20380 completed with exit 1: 2,705 Python tests / 170 worker batches, two failed workers and zero import errors. These interrupted and failed runs remain historical failures.

The restarted full fresh semantic run, session 87183, subsequently completed with exit 0. Log: `connector-concurrent-authorization/.local-output/concurrent-authorization/full-final-analyze-2.log`. Fresh unsigned SDK/test and host builds passed; compiler and semantic verifiers cover all 1,365 first-party Swift files. All eight groups reported zero violations: iOS 339/339/338/338 and host 3/3/3/2. This is one complete fresh semantic pass, superseding the earlier pending full-semantic status.

The complete standalone package run passed with exit 0: 2,672 tests / 542 suites / eight bundles. Merged production line coverage is 93.86% (37,242/39,677), above the unchanged 93.08% floor. These component results do not establish a complete current repository check. At this handoff, current fullcheck session 91383 on committed Main `ea584e83` remains pending separately. The earlier bounded native task closures remain valid for their recorded source and tested boundary; no wider appearance, device, provider or complete current fullcheck acceptance is claimed here. This update changes no task checkbox.

## Deterministic lifecycle fixture startup

The aggregate check exposed two synthetic fixture failures before their asserted process outcomes: a 0.1-second deadline expired before exit 7, and the timeout test could fire before its owned descendant wrote its PID. The capacity outcome matrix now controls process outcomes and its clock while retaining actual slot acquisition/release assertions. The lifetime fixture waits for a bounded explicit startup signal before injecting the original timeout; launcher/descendant cleanup and unrelated-process survival still use actual processes. Real-clock admission and eight-process/four-slot tests remain unchanged.

Focused capacity and ownership regressions passed: 15 tests. These changes repair fixture preconditions; they do not establish a Chrome shutdown fix or a complete aggregate pass. Production deadlines and retry behavior are unchanged.

## Isolate synthetic fixture admission

A combined run exposed another fixture failure: unrelated real browser work consumed a synthetic cleanup fixture's three-second deadline while it waited for the shared render lease. A separate exit-7 fixture spent its ten-second budget in the same admission path. These fixtures now use private temporary lease directories; they retain actual locks, process cleanup, original exception fields, and their existing deadlines. Production shared admission is unchanged.

Focused observed green: capacity 10 tests in 2.262 seconds, ownership five in 0.921 seconds, cleanup three in 0.521 seconds. The final combined helper candidate passed 22 tests in 4.416 seconds; its real cross-process test observed peak four and active zero. Independent source review found no actionable defect. Full browser acceptance remains separate.

## Printed Chrome exit diagnostic follow-up

Base: `4e52108f3c636e0039315ec7692cb40117f84f5b`, isolated `browser-exit-diagnostic`. The connector full check's chart-label case exited 2; the old helper retained stderr on CalledProcessError but the standard worker traceback omitted that field. The original Chrome cause remains unknown.

Spec validation passed before behavior. `PYTHONPATH=tools/tests mise exec -- python3 -m unittest -v test_chrome_exit_diagnostics` observed three real-child regression failures on the unchanged helper (exit 1, 1.226 s; `.local-output/browser-exit/red.log`). Adding bounded-output coverage gave four expected failures (exit 1, 0.846 s; `red-bounded.log`). The synthetic child prints known diagnostics and exits 2; it is not a Chrome or renderer fixture.

After adding only a bounded exception note, `PYTHONPATH=tools/tests mise exec -- python3 -m unittest -v test_chrome_exit_diagnostics test_chrome_cleanup_failures` exited 0: seven tests in 2.486 s (`green.log`). They preserve exception type, exit status, args, complete stdout/stderr fields and denied-cleanup cause. Printed stderr preserves the first/last 8,192 characters, explicitly counts omitted characters and reports empty stderr. DOM stdout is not included in the note. Timeout, lease, cleanup and render assertions are unchanged.

Root separately ran the exact failed real Chrome method once on the unchanged helper: `test_root_mockup_audit_oct14_ip.LeadMeasureTests.test_the_wider_net_worth_chart_keeps_its_labels_apart_in_both_languages`, exit 0 in 16.713 s. Its log is the frozen connector candidate's `.local-output/concurrent-authorization/chrome-exit2-reproduction.log`. This pass produced no failing stderr and is not evidence that the diagnostic patch fixes the original exit-2 cause. No B real Chrome launch or full-suite claim is made.

Python compile checks, strict OpenSpec validation and diff whitespace validation passed for the diagnostic candidate. Root owns combined evidence/tasks integration with the separate timing-fixture corrections.

After interruption, the same seven focused synthetic diagnostic/cleanup tests passed again in 1.912 seconds (`recovery-green.log`); Python compilation, strict OpenSpec validation and diff whitespace checks passed. No real Chrome run was repeated.

The diagnostic synthetic-child fixtures now use a private real lease directory under each owned temporary root. They keep the same five-second deadline and actual flock/cleanup behavior. The seven focused tests passed in 2.703 seconds (`isolated-green.log`). A separate four-test run passed with every slot of the inherited shared directory held throughout (`isolated-contention-green.log`); the fixture selects its own free directory. This prevents unrelated real Chrome work from consuming the diagnostic fixture deadline; it does not change production shared capacity or explain Chrome exit 2.

A bounded negative control loaded the previous diagnostic fixture source as an off-tree temporary module, with all four slots of an owned synthetic inherited lease directory locked. Its exact nonzero-exit diagnostic case failed with `RenderCapacityTimeout` after 5.013 seconds, before the asserted `CalledProcessError`. The current private-directory fixture passed the same case in 0.194 seconds while the same four descriptors remained locked (`isolation-negative-control.log`). No real shared lease, Chrome process, production code or timeout value was changed for this control.
