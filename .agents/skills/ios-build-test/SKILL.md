---
name: ios-build-test
description: Select and run Veyrandi validation lanes, regenerate the XcodeGen project, and diagnose local build or Simulator test failures. Use for project graph changes, Swift checks, iOS tests, and Simulator builds.
---

# Veyrandi build and test

Paths are relative to the repository root. Read `README.md` for tool versions and
`docs/architecture.md` for module and platform boundaries.
For unit, UI, e2e, screenshot lanes, and baseline review, read `docs/testing.md`.

For UI changes or visual validation, read
[native UI quality](references/native-ui-quality.md). For compiler settings,
concurrency diagnostics, task lifetime, or Swift API advice, read
[Swift boundaries](references/swift-boundaries.md). Load only the affected reference.
For launch, memory, networking, or code speed measurements, use
[ios-performance](../ios-performance/SKILL.md).

| Command | Use |
| --- | --- |
| `./tools/check.sh` | Static checks, skill and project verification, and portable Swift package tests |
| `./tools/lint.sh` | SwiftLint and swift-format only (also part of `check.sh`) |
| `./tools/analyze.sh` | Fresh compiler logs and semantic checks; select through [local acceptance](../../../docs/testing.md#select-local-checks) and [code quality](../../../docs/code-quality.md#semantic-analysis) |
| `./tools/build.sh` | Ad-hoc signed iOS Simulator app build that can launch |
| `./tools/test-ios.sh <lane> Target/Class[/method] ...` | Targeted Simulator tests, the default: `unit`, `ui`, `large-text` (the UI tests at the largest text size, which `ui` leaves out), `e2e`, or `snapshot` with the classes or methods that cover the change. The script refuses a lane without filters |
| `./tools/test-ios.sh --full <lane>` | A complete lane: `all` (the full Simulator gate), `unit`, `ui`, `large-text`, `ipad`, `e2e`, or `snapshot`. The complete `ui` lane takes hours, so give `--full` only on the owner's request or for release validation |
| `./tools/record-snapshots.sh` | Explicit screenshot recording; creates review candidates, never a test pass |

`project.yml` owns the
Xcode graph; run `python3 tools/verify-project.py --write` after graph changes
and review the generated `Veyrandi.xcodeproj` diff. Plain `xcodegen generate`
names a project folder after the checkout directory, so do not commit its output
from a worktree.

For iOS tests, list available devices first with
`xcrun simctl list devices available`. Use a dedicated iPhone 17 Simulator with
the current exact toolchain and runtime in the
[screenshot profiles](../../../docs/testing.md#screenshot-profiles).
Earlier profiles require their original toolchain. The `ipad`
lane needs a dedicated iPad Simulator and rejects a phone before it builds. Run:

```sh
VEYRANDI_SIMULATOR_ID='<dedicated-simulator-udid>' ./tools/test-ios.sh <lane> <Target/Class>
```

A chosen Simulator must not contain unrelated work. Keep build and test results
in `.local-output/`. Inspect the exact diagnostic before retrying a failed lane.
The aggregate lane includes screenshot comparisons and needs an exact rendering
profile. Select focused or full acceptance through `docs/testing.md`; a bounded
change can complete with its targeted tests. Explicit recording produces
review candidates; verify comparison mode after image review.
A SwiftPM test pass proves portable behavior; a Simulator build proves compilation;
a Simulator test proves only the flows and assertions that ran on that runtime.
State the command, destination, result, and any missing lane in the handoff.

This repository has no paid Apple Developer account. Use the Simulator lanes, which sign
ad hoc without an account, for normal development. Device signing, account changes, archive uploads,
and distribution require a separate authorized task and release setup.
