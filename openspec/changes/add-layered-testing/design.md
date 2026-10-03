# Design

## Context

The app is a SwiftUI shell with a shared identity contract. Xcode 27.0 is installed
locally; the hosted ARM64 runner provides Xcode 26.6 and iOS 26.5. No finance flow,
persistence, or remote service exists. See proposal.md for the requested outcome.

## Goals / Non-Goals

Provide real checks of existing surfaces and a clear procedure for later features.
Do not invent a product flow, paid service, database, or extra platform target.

## Decisions

Use Swift Testing for shared unit tests. Use native XCTest/XCUIAutomation for UI
and e2e in separate targets; distinguish screen contracts from full app journeys.
Maestro and Appium add drivers and runtimes with no current Apple-only benefit.
Use Point-Free SnapshotTesting 1.19.6, exact and test-only, with XCTest hosting of
HomeView. Native screenshot attachments provide diagnostics, not image comparison.

Use five fixed render configurations, exact pixel comparison, en_US_POSIX and UTC.
Pin CustomDump 1.7.0 and XCTestDynamicOverlay 1.11.0 to prevent compiler-specific
manifest identities from invalidating the shared strict package lock. These are
transitive graph constraints, not app link dependencies. Keep distinct profiles
for each Xcode build/SDK, iOS runtime build, iPhone device,
and ARM64 host. Render tablet layouts on that same fixed Simulator; this does not
prove real tablet interaction. Unsupported profiles fail rather than use newest OS.

Normal runs use record .never. A separate explicit recording command and manually
dispatched CI job generate candidates. Initial hosted candidates are fetched,
inspected, committed, and tested again. CI never approves a baseline automatically.

Public test boundaries: shared AppIdentity values; the installed app's visible home
screen and process lifecycle; HomeView image output; the test command's lane and
environment errors. Keep test frameworks out of production link dependencies.

## Risks / Trade-offs

- Toolchain and OS pixels change: keep profiles separate and review each update.
- Full UI runs are slow: allow focused development lanes; the aggregate gate stays full.
- Empty app cannot test financial journeys: add those from authorized specs with TDD.
- SwiftUI hosting differs from an installed app: keep native UI/e2e checks and attachments.
- Initial recording fails assertions by design: report candidate creation separately,
  then require a real comparison pass after review.
