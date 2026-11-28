## Why

Agents ran complete Simulator lanes with no filter 40 times between 2026-10-08 and 2026-11-25. Three of these runs came after the 2026-11-27 rule to run tests by name. A complete `ui` lane takes hours. On 2026-11-28 the owner decided that targeted tests come first by default, and that a complete lane runs only on explicit request.

## What Changes

- `tools/test-ios.sh` needs a lane and one or more `Target/Class[/method]` filters. A lane with no filter, a bare target, and a missing lane fail before a build or device action.
- `tools/test-ios.sh --full <lane>` runs a complete lane, including `ipad` and `all`. `--full` takes no filters.
- The guides, the `ios-build-test` skill, and the `simulator-runner` and `ci-triager` agents give targeted commands first and `--full` only on the owner's request or for release validation.
- The scenarios of the complete `ui` and `large-text` lanes name `--full`.

## Capabilities

### Modified Capabilities

- `test-validation`: local Simulator lane selection.

## Impact

`tools/test-ios.sh`, `tools/record-snapshots.sh` (one message), `tools/tests/test_test_lanes.py`, `tools/tests/test_xcode_workers.py`, `AGENTS.md`, `README.md`, `docs/testing.md`, `docs/ci.md`, the `ios-build-test` and `ios-visionkit` skills, and the two plugin agents. CI does not use `tools/test-ios.sh`, so CI lanes do not change. No app behavior, dependency, or toolchain change.
