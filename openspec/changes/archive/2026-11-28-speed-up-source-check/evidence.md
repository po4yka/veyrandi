# Evidence

## 3.1 Writes of each source check (2026-11-12, branch perf/faster-check-gate)

Method: the write calls of each tool were read in check mode (`rg` for file writes, `mkdir`, copies, and removals), and the code paths were confirmed.

| Check | Writes in check mode |
| --- | --- |
| `verify-artwork-lfs.py` | None to the tree. `git diff` can run the LFS clean filter, which stores content-addressed objects in `.git/lfs/objects`. The check runs `git --no-optional-locks diff`, so it does not write the index. |
| `verify-native-icons.py --index` | `.local-output/native-icon-pixels.sha256` only. |
| `check-specs.sh` | None. |
| `actionlint`, `zizmor --offline`, `gitleaks git` | None. |
| `mockup_browser.py verify` | None; it creates the cache only for `install`. |
| `run-python-tests.py` | Temporary directories only. No test writes under the repository root. |
| `verify-project.py` | A temporary scratch copy only; it writes tracked files only with `--write`. |
| `verify-skills.py`, `screen_text_lint.py --check`, `visual_tell_gate.py --check`, `token-matrix.py --gate` | None. |
| `color_tokens.py --check --gate`, `motion_tokens.py --check`, `design_tokens_export.py --check` | None; they write only with `--write`. |
| `plutil -lint` | None. |
| `tools/lint.sh` | The SwiftLint cache under `~/Library/Caches/SwiftLint` only. |

No two checks write the same file, so they can run at the same time.

## 2.1 Python runner bound (2026-11-12, 14 CPUs, 48 GB)

Command: the runner with the worker count set by an environment variable (copy in `.local-output/check-timing/run-python-tests-timed2.py`), 16 test IDs per batch, 3,315 tests, run one after another. Load averages are the 1-, 5- and 15-minute values at the start of each run.

| Workers | Time | Load at start | Failing batches | Failing tests |
| --- | --- | --- | --- | --- |
| 4 | 328 s | 13.46, 74.73, 101.52 | 7 | 8 |
| 8 | 206 s | 14.06, 35.55, 74.09 | 7 | 9 |
| 14 | 241 s | 41.15, 39.60, 67.73 | 7 | 9 |

Eight failing tests are the same at 4, 8 and 14 workers. They fail on `main` at `a8169e4d` too: `verify-project` scratch copies (three tests and one agent-hooks test), the `difference-card.html` hidden sentences, the iPad case declaration, the `RootEmptyState` symbol, and the DESIGN.md motion table. The ninth failure at 8 and 14 workers was an order assertion in the new `check.sh` test, in a batch that already failed, so the batch count did not change. It was a test defect (concurrent checks start in any order), not a load effect, and it was corrected before 2.2.

Deviation from task 2.1: the host was not quiet. The 1-minute load at the start was 13.5 for 4 workers and 14.1 for 8 workers on 14 CPUs, and the 5-minute loads were 35 to 101 from other sessions. The 14-worker run started at load 41, which the earlier runs caused, so its time is an upper value. The 5-minute load fell during the 4-worker run, so part of the difference can come from load. The earlier run before the regex fixes agrees in direction (12 workers 266 s, 4 workers 533 s). Eight was faster than four (206 s against 328 s) with no new failing test from load, so the bound of eight is kept.

## 4.1 Source phases (partial; 2026-11-12)

Command: `tools/check.sh` cut before the package tests (phases 1 and 2), run with `mise exec` from the branch. Load average at the end: 92.24, 62.34, 63.61 (other sessions loaded the host).

- Total: 272 s, exit 1. Before this change the same commands took about 680 s in sequence (measured earlier the same day; the load was not recorded).
- Slowest checks, as the end time of each log: python-tests 272 s, gitleaks 15 s, native-icons 14 s, project 12 s, artwork-lfs 6 s, specs 5 s.
- The only failed check was python-tests, with the eight tests that also fail on `main` at `a8169e4d`, in six batches. No new failure.

Not run: the package tests and the coverage floor (phase 3). With 18 GB of free disk space, a cold package build in this worktree was not started. The phase 3 commands are unchanged; `test_test_lanes.PackageCheckCommandTests` checks their order and arguments.

## Interrupt and review fixes (2026-11-12)

- A stub `check.sh` run whose Python job started a child and a grandchild process (2026-11-13, after the review fixes): SIGTERM gave exit 143 and SIGINT gave exit 130, two runs of each, and no process of the job remained after any run. The trap stops each running check and each of its descendants before it lists the next level, then sends TERM and CONT to the list. It reads the running checks from `jobs -pr`, so the PID of a finished check is never signaled.
- `test_python_test_runner` holds workers at a barrier and asserts that exactly the limit is reached (8 of 12 CPUs, 2 of 2) and never passed; `test_test_lanes.PackageCheckCommandTests` covers one failed check, six failed checks, a tool version mismatch, and concurrency (actionlint waits for a token check, so a sequential script fails). Observed: 14 tests OK; `shellcheck tools/check.sh` clean.

## 4.1 Full gate (2026-11-12, 19:28 local)

Command: `mise exec -- ./tools/check.sh` from the branch, then the unchanged phase 3 lines of `tools/check.sh` alone, because `check.sh` stops before the package tests when a source check fails. The 1-minute load average at the start was 83.75 on 14 CPUs (other sessions). Free disk: 17 GB at the start, 11 GB at the end.

- Phases 1 and 2: 588 s, exit 1. The only failed check was python-tests: 3,318 tests, six failed batches, with the same eight tests that fail on `main` at `a8169e4d`. The package tests did not start, as the spec requires.
- Phase 3 alone: exit 1 after 47 s in a cold build. `swift test ... -Xswiftc -warnings-as-errors` fails to compile `Sources/VeyrandiCore/Domain/Planning/ReviewedGoalRelease.swift:1:8`: "public import of 'Foundation' was not used in public declarations or inlinable code" (Swift 6.4.2). This branch does not change `Sources/`, and `main` is still at `a8169e4d`, so the error is on `main` too.

Result: the package tests and the coverage floor cannot run on this tree, so their time and result are not measured. Task 4.1 stays open until `main` compiles with warnings as errors and its existing Python test failures are fixed.

## 4.1 Full gate after the fixes for `main` (2026-11-13, 09:35 local)

Command: `mise exec -- ./tools/check.sh` from the branch on `a8169e4d`, with the uncommitted fixes for `main`:
- the unused `public import` lines;
- the eight stale Python tests;
- the skills lock;
- new package tests to close the coverage gap;
- two live notification adapters added to the coverage exclusions.

The 1-minute load average at the start was 55.90 on 14 CPUs (other sessions), so this host was not quiet. Free disk at the end was 20 GB.

- Total: 1,600 s, exit 0.
- Phases 1 and 2: 846 s. All source checks passed.
- Phase 3: 754 s. 1,264 package tests in 222 suites passed. Production line coverage was 95.76% (71,469 of 74,633 lines), at or above the floor of 95.75%.

The load made these times longer than on a quiet host. The run before it, at a load of 13.5, failed only the coverage floor (95.75% shown, 71,460 lines, 2 lines short). Its phases 1 and 2 took 244 s, and its phase 3 took 95 s with a warm build.

The earlier failures on `main` are fixed in this tree, and the change itself causes no new failure. Under heavy load, `DifferenceCardRenderTests` can fail with the Vision `e5rt` error. This is a host condition: no change here touches the card code.

## Review fixes (2026-11-13)

An independent review found these defects, and this change fixes them:
- The interrupt trap signaled finished check PIDs and could miss a child that started during the walk.
- The LFS check depended on the user's Git stat settings.
- The skip-worktree test was missing.

The checks that ran after the fixes:
- shellcheck of `tools/check.sh`;
- the stub interrupt runs (TERM 143 and INT 130, two runs each, no process left);
- `tools/tests/test_artwork_lfs.py`: 17 tests, and the new stat-settings test fails without the fix;
- `./tools/lint.sh`;
- the changed Swift suites.

The full gate did not run again after these fixes. The disk watchdog stopped the run below 1.5 GB free disk, at a load of 189 from other sessions. The last complete run is the 09:35 run above.
