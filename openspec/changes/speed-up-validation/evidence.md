# Evidence

Scope: validation tooling, test helpers, the Xcode scheme, CI, and documentation. No app, financial, or data format behavior changes.

The host was shared with other agent sessions during this work (load average 120 to 800 on 12 cores). Absolute local times are inflated; ratios, CI logs, and output comparisons are the evidence.

## Baseline

- CI run 38048229498 (push, 2026-10-10): repository check 7.5 min, of which `Ran 1009 tests in 371.168s`; Release build 2.3 min; analysis 27.7 min (full, 707 files in 4 groups); Simulator gate 21.8 min. Runs 38080888175 and 38039447204 show the same pattern (analysis 28.0 and 28.9 min).
- Local, sequential `python3 -m unittest discover -s tools/tests`: 1,961 s for 1,631 tests at load 140 to 280.
- Other `check.sh` steps: OpenSpec 2.0 s, actionlint 0.5 s, zizmor 0.2 s, gitleaks 5.9 s, SwiftLint 2.6 s (the cache made no difference), swift-format 5.1 s.
- CPU profile of one mockup render in the test runtime: 45% in `matches()` and its regular expressions, called by `getElementById` and `querySelector` for every element.

## TDD at the command boundary

- `tools/run-python-tests.py`. Red: `python3 -m unittest tools.tests.test_python_test_runner` ran 4 tests; all failed because the command did not exist. Green: the same 4 tests passed (pass with count, one failure named, import error named, worker without a result).
- `tools/test-ios.sh` build directory. Red: `test_the_build_directory_is_the_given_one_or_the_local_default` failed with `.local-output/DerivedData` where the given directory was expected. Green: 2 tests passed.

## Refactor equivalence

- `mockup_runtime.cjs`: the element trees of 10 screen and language pairs after up to 6 interactions each are identical before and after (SHA-1 of the serialized tree). Minimum time for six renders: 302 ms before, 227 ms after.
- Chrome batching: the old helpers recorded all 79 probes of `test_root_mockup_signature.py` on a frozen copy of the mockup (13 tests timed out at 90 s under load and were recorded again with a longer guard). The batched helpers replayed the same cases: 0 different results. The module now starts Chrome about 40 times instead of 79; the caption test starts it 4 times instead of 30.

## Build reuse

`xcodebuild build-for-testing` with the exact analysis arguments in a fresh directory: 907 Swift compiles, 18 links, 3.8 min at load about 500. The test action's build (`-destination platform=iOS Simulator,id=...`, no architecture override) in the same directory then ran 0 Swift compiles, 0 links, and 1 asset catalog compile, and succeeded.

## Checks

- `./tools/check.sh` passed in 494 s at load 160 to 260: `Ran 1648 tests in 103 workers; 0 failed workers; 0 import errors.`, Swift tests, and `Production line coverage 93.08% meets the floor 92.77%.` The first run found a misplaced `strict=True` in the Flow test, named by the runner; the fix passed.
- actionlint and zizmor passed. The analysis scope selection ran with a stub `analyze.sh` for `pull_request`, `push` with a known tip, a zero tip, and an unknown tip, `schedule`, and `workflow_dispatch`; each selected the expected scope and wrote `VEYRANDI_DERIVED_DATA`.
- `python3 tools/verify-project.py`: the project matches `project.yml`.
- `./tools/openspec.sh validate speed-up-validation --strict --no-interactive` passed.

Not run: the Simulator gate with `VEYRANDI_DERIVED_DATA` on a booted dedicated Simulator, and a full `./tools/analyze.sh`. The next CI run exercises both; locally run `./tools/analyze.sh`, then `VEYRANDI_DERIVED_DATA=<analysis directory>/DerivedData ./tools/test-ios.sh`.
