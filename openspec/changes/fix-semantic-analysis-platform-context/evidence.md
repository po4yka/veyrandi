# Evidence

Base: `571e1a012e626d304d8d955c1cb73a3b9ed793e9`. Candidate is an archive only, not an independent Git checkout. No parent index, live source, device or compiler action was changed.

## Red

`python3 -m unittest discover -s tools/tests -p test_analysis_scope.py`: 21 tests, 1 expected failure: no host build recorded by the real shell entry point. `.local-analysis-red.log`.

## Green

Same 21 tests passed. `test_analysis_platforms.py`: 13 tests passed, including composite conditions, target/SDK mismatch, missing/cyclic actual response lists, source diagnostics and exact selected union. Combined non-compiler tool regression: 47 tests passed (`.local-tools-final-green.log`).

Both OpenSpec changes passed strict validation before production edits.

## Remaining acceptance

Full fresh iOS + host compilation and real SourceKit semantic analysis are not run here. Root must run `build-gate -- ./tools/analyze.sh` in its own-Git integration clone. Mixed files receive host semantic analysis plus iOS compilation, not semantic coverage of every inactive branch.

## Actual host argument follow-up

Root's `audit-followup-final-main/.local-output/current-main-analyze.log` reached a successful host build in 130.72 seconds, then failed while opening `loader_path`. The actual host log forwards all four runtime paths through `-Xlinker`. Its 47 host driver invocations use `arm64-apple-macos26.0`; the unrelated manifest invocation uses `macosx14.0`.

In the isolated `analysis-loader-fix` candidate, strict validation of the added scenarios passed before production edits. Actual parser red: `python3 -m unittest discover -s tools/tests -p test_analysis_compiler.py`, five tests, two failures and two errors. The forwarded runtime path and linker file list caused file lookup errors, a linker operand falsely counted as Swift input, and a missing forwarding operand did not fail. The genuine missing Swift response test remained green. `test_analysis_platforms.py` reported 14 tests with one failure for the actual `macos26.0` target spelling. Logs: `.local-output/loader-red.log` and `target-red.log`. An earlier fixture used an unresolved temporary-directory symlink; it was corrected before these recorded reds.

The correction keeps each `-Xlinker` operand opaque to Swift response expansion and source/target/SDK evidence. Genuine Swift response files and driver file lists still expand; missing and cyclic files still fail. Both `macos` and `macosx` target spellings require a MacOSX SDK. No platform fallback, missing-input allowance or diagnostic filter was added.

`PYTHONPATH=tools/tests python3 -m unittest test_analysis_scope test_analysis_platforms test_analysis_compiler test_chrome_profile_isolation test_xcode_workers` passed 51 tests in 9.405 seconds. This is the actual current focused suite count; no compiler or browser application was launched. Log: `.local-output/focused-green.log`.

The corrected `analysis_platforms.py` was run with a separate copied scope against Root's existing `static-analysis.aXI5dG/build.log` and `host-build.log`, using the original frozen source root. It exited 0 and planned exactly 1365 selected files: 11 host and 1354 iOS, with full iOS compiler inventory 1365. Output: `.local-output/actual-evidence/platform-plan.log`. This validates parsing and partitioning of real compiler evidence only. It does not run SourceKit, establish source freshness after later edits, or close the full semantic gate. Root must integrate the patch and observe the complete fresh analyzer result.
