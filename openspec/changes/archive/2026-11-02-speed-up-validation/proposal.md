# Proposal

## Why

The validation lanes are slow. CI run 38048229498 took 60 min. The repository check spent 371 s of 7.5 min on 1,009 Python tool tests that run one at a time. The suite now has 1,631 tests, so it reaches the 10 min step limit. Semantic analysis took 28 min on every push to `main`, after the pull request had already analyzed the changed files. The Simulator gate made a second cold build of the targets that analysis had just built, with code coverage that no check reads. One caption test started headless Chrome 30 times.

## What Changes

- The repository check runs the Python tool tests in parallel worker processes. A failed test, an import error, or a failed worker fails the check.
- The mockup test runtime finds elements without a full selector match for each element.
- Headless Chrome layout probes run a list of cases in one browser launch. Each case keeps its own page.
- A push to `main` analyzes the Swift files changed since the previous `main` tip. The nightly and manual runs still analyze all files. A push without a known previous tip analyzes all files.
- CI runs the Simulator gate in the build directory of the fresh analysis build.
- The Simulator test action does not collect code coverage. The package coverage floor stays in the repository check.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `development-workflow`: validation lanes run in bounded time without less coverage.

## Impact

Changes `tools/check.sh`, `tools/test-ios.sh`, a new `tools/run-python-tests.py`, `tools/tests/mockup_runtime.cjs`, the Chrome helpers in `tools/tests/test_root_mockup_signature.py`, `project.yml`, the generated Xcode project, `.github/workflows/ci.yml`, and the testing and code-quality documentation. The app, financial behavior, and data formats do not change.
