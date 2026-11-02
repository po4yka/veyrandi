# Tasks

## 1. Python tool tests

- [x] 1.1 Write failing command tests for `tools/run-python-tests.py`: pass, one failure, import error.
- [x] 1.2 Implement the runner and use it in `tools/check.sh`.
- [x] 1.3 Make element lookup in `mockup_runtime.cjs` stop at the first match; compare rendered pages before and after.
- [x] 1.4 Run Chrome probe cases in batches; compare every probe result before and after.

## 2. CI and Simulator gate

- [x] 2.1 Write a failing test: `test-ios.sh` uses `VEYRANDI_DERIVED_DATA` when it is set and `.local-output/DerivedData` when it is not.
- [x] 2.2 Implement the build directory option; remove Simulator coverage from `project.yml` and regenerate the project.
- [x] 2.3 Select push analysis scope from the previous tip and reuse the analysis build in `ci.yml`; pass actionlint and zizmor.
- [x] 2.4 Update `docs/testing.md` and `docs/code-quality.md`; pass strict OpenSpec validation and the repository check.
