## Why

A full Apple CI run with the native lanes took 218 to 234 minutes (runs 48586691952 and 48516164948). The native group waited for the iOS analysis part 1 (about 122 minutes) and a signed build after it, and the queue of five macOS jobs held the head of this chain for up to 36 minutes. The swiftlint `unused_import` analysis used about 416 of about 600 macOS runner minutes of each run, also on nights with few changed files.

## What Changes

- The native group no longer waits for the semantic analysis. It makes one fresh signed build, discovers all thirteen test targets, runs the unit and snapshot lanes and publishes the discovery for the finalizer. The `prepare` job is removed; its analysis part becomes part 1 of the `ios-semantic` matrix.
- The Mac semantic analysis starts after Release on the same runner, also when Release fails, so a full run starts at most seven macOS jobs.
- The Sunday run and each manual run analyze all files. The other nights analyze the iOS files changed since the commit of the last full run whose iOS analysis passed. A Linux job selects the scope and one iOS part for each 825 files, at most four.
- Measurement: in a full run, part 1 uses two analyzer processes and the other parts four, and each part reports the processor count and memory of its runner.

## Impact

- Specs: `development-workflow` (hosted runners, weekday analysis scope), `test-validation` (native build reuse, phase bounds).
- Code: `.github/workflows/ci.yml`, `tools/ci-ios.py`, `tools/ci-analysis-plan.py`, `tools/analyze.sh` and their tests; `docs/ci.md`, `docs/code-quality.md`, `docs/testing.md`.
- The `gate-main-merges` delta of the hosted-runner requirement gets the same native-lane scenario, so either archive order keeps it.
