# Design

## Context

See proposal.md for the motivation. `./tools/check.sh` is the local gate and the only command CI runs for source checks (`ci.yml` step "Check source, specifications, and tests"), so a change to `check.sh` gives CI the same behavior with no workflow edit. SwiftPM writes the coverage report as JSON at the path printed by `swift test --show-codecov-path`. Each file entry has `summary.lines.count` and `summary.lines.covered`.

## Goals / Non-Goals

- Goal: fail the gate when production line coverage drops below the value measured now.
- Non-goal: per-module floors, mutation testing, coverage of UI, snapshot or e2e lanes, or a coverage report artifact. The finding suggests a floor for core engines; one floor over `Sources/` is the smallest gate that detects a drop, and a per-module floor can be added when a module needs it.

## Decisions

- A Python script, `tools/verify-coverage.py`, does the comparison. The repository already tests its tooling with Python `unittest` (`tools/tests`), and `check.sh` already runs Python verifiers. A shell `jq` pipeline would have no unit test. A library such as a hosted coverage service would add a production dependency and a network path for no gain.
- The measure is the sum of covered lines over the sum of executable lines of files whose path contains `/Sources/`. Test files are excluded, because tests have near 100 percent coverage and would hide a drop in production code.
- The floor lives in `config/coverage-floor.json` as `{"lines": <percent>}`. It is the measured value, rounded down to one decimal. Measured on the integrated tree: 96.32 percent (18119 of 18811 lines), floor 96.3. The slack is 0.02 percent, so the gate fails on a real drop but not on rounding.
- A missing report, invalid JSON, a missing floor file or a report with no `Sources` line fails the command. A silent pass on an empty report would defeat the gate.
- `check.sh` keeps one `swift test` run and adds `--enable-code-coverage` to it, then calls the verifier. No second test run.
- Public test boundary: the command line of `verify-coverage.py` (exit status and messages), tested with fixture reports.

## Risks / Trade-offs

- Coverage instrumentation makes the debug test build slower, and the first run after a switch rebuilds the package. The CI timeout for the check step is 10 minutes; the instrumented run on this tree measured well inside it locally. If CI shows a timeout, raise the step timeout, not the floor.
- Line coverage can vary with test order for code reached only through timing. The slack of 0.02 percent covers rounding only. If a flaky drop appears, fix the test, not the floor.
- The floor protects a ratio, so adding untested code lowers the ratio only slightly in a large tree. This is accepted for a first gate; the finding is low severity.

## Migration Plan

None. The app is unpublished and the gate is new. Rollback is reverting the commit.
