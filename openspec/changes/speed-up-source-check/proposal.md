## Why

`tools/check.sh` is the only check on ready PRs and main pushes, and it took about 11 minutes before `swift test` on a 14-core host. The Python tool tests took 533 s of that: two test regular expressions backtracked quadratically, and the runner may use at most four workers (requirement "Bounded nonempty Python source-check runner" in `add-app-navigation-shell`, which records no reason for the number). The artwork checks rehashed 2 GB and decoded every icon pixel in pure Python on each run. Every step runs in sequence, so the gate waits for the sum of all steps.

## What Changes

- Already done on branch `perf/faster-check-gate`: the two quadratic test regular expressions are anchored, the icon validator reuses its pixel result while the script and both icon manifests are unchanged, the artwork LFS check uses Git's index comparison instead of a full rehash, and `tools/lint.sh` uses the SwiftLint cache and parallel swift-format.
- The Python tool test runner uses more than four workers, with a fixed upper bound that the measured host memory supports.
- `tools/check.sh` starts the independent source checks at the same time, waits for all of them, names each failed check with its output, and then runs the package tests and the coverage floor as before.
- The four-worker requirement in `add-app-navigation-shell` is replaced by the new runner requirement, so the two changes do not conflict.

## Capabilities

### Modified Capabilities

- `test-validation`: source-check runner concurrency, concurrent source checks, and reuse of unchanged artifact results.

## Impact

tools/check.sh, tools/run-python-tests.py, tools/verify-native-icons.py, tools/verify-artwork-lfs.py, tools/lint.sh, the tests that cover them (test_python_test_runner.py, test_test_lanes.py, test_verify_native_icons.py, test_artwork_lfs.py), two mockup test modules, docs/testing.md, docs/ci.md, and the delta spec of add-app-navigation-shell. CI keeps the machine gate, the host lock, and the same set of checks. No app behavior, dependency, toolchain, or runner change.
