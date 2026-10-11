# Design

## Context

Measured on CI run 38048229498: repository check 7.5 min (Python tool tests 371 s), Release build 2.3 min, analysis 27.7 min, Simulator gate 21.8 min. 1,492 of 1,631 Python tests start `node` on the 2.3 MB root mockup. The largest test class has 92 tests, and two modules have 551 and 455 tests. `actions/checkout` cleans `.local-output`, so every CI Simulator gate is a cold build.

## Decisions

- Public boundary: `tools/run-python-tests.py [DIRECTORY]`. It discovers tests with the standard loader, splits the test IDs into batches, and runs each batch in a `python3 -m unittest` worker process, `os.cpu_count()` workers at a time. Batches use test IDs, not modules or classes, so the largest class does not set the duration. It uses only the standard library. pytest-xdist would add a dependency for the same result.
- `mockup_runtime.cjs`: `getElementById` compares the `id` attribute in a depth-first walk, and `querySelector` stops at the first match. Document order and results do not change.
- Chrome probes: one launch loads a host page with one full-viewport iframe per case. Each case has its own page file, its own document and state, and its own fragment. The iframes are fixed at the same position, so each one is in the viewport and Chrome does not throttle it as off-screen. Each page posts its result to the host. The host writes all results when every page has posted. Batches have at most 8 cases to limit memory.
- Push analysis uses `github.event.before`. A push checks out full history (27.8 MiB pack), so the previous tip is present unless a force push removed it. A zero SHA or a missing commit selects all files. A cancelled push run leaves its commits to the next nightly full analysis; this is the accepted gap.
- `test-ios.sh` reads an optional `VEYRANDI_DERIVED_DATA` build directory. CI sets the directory to the analysis `DerivedData` after analysis passes. Analysis still builds in a fresh directory, so its compiler evidence is unchanged.
- The scheme's `gatherCoverageData` is removed. No tool reads Simulator coverage. Coverage instrumentation would also make the test build differ from the analysis build.

## Validation boundary

TDD at the command boundary for `run-python-tests.py` (temporary test directories) and for `test-ios.sh` (a fake `xcodebuild` that records its arguments). The runtime and Chrome changes are refactors: each probe output and each rendered page must be the same before and after. The CI analysis selection is checked with actionlint, zizmor, and a shell run of the selection with each event type.

## Risks / Trade-offs

- Parallel tests compete for CPU with other jobs on a shared Mac; the CI host lock already serializes CI jobs.
- An import that becomes unused in an unchanged file is found by the nightly run, not by the push run.
- The Simulator destination recompiles the asset catalog for the device; all Swift and link tasks are reused.
