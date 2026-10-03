---
name: ios-build-test
description: Select and run Cost Of Live validation lanes, regenerate the XcodeGen project, and diagnose local build or Simulator test failures. Use for project graph changes, Swift checks, iOS tests, and unsigned Simulator builds.
---

# Cost Of Live build and test

Paths are relative to the repository root. Read `README.md` for tool versions and
`docs/architecture.md` for module and platform boundaries.

Use `./tools/check.sh` for static checks and portable Swift tests. Use
`./tools/build.sh` for an unsigned iOS Simulator build. `project.yml` owns the
Xcode graph; run `xcodegen generate` after graph changes and review the generated
`CostOfLive.xcodeproj` diff.

For iOS unit and UI tests, list available devices first with
`xcrun simctl list devices available`. Use a dedicated Simulator and run:

```sh
COST_OF_LIVE_SIMULATOR_ID='<dedicated-simulator-udid>' ./tools/test-ios.sh
```

A chosen Simulator must not contain unrelated work. Keep build and test results
in `.local-output/`. Inspect the exact diagnostic before retrying a failed lane.
A SwiftPM test pass proves portable behavior; an unsigned build proves compilation;
a Simulator test proves only the flows and assertions that ran on that runtime.
State the command, destination, result, and any missing lane in the handoff.

This repository has no paid Apple Developer account. Use the unsigned Simulator
lanes for normal development. Device signing, account changes, archive uploads,
and distribution require a separate authorized task and release setup.
