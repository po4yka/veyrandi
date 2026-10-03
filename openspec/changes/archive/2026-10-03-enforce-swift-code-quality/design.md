# Design

## Context

SwiftLint 0.65.1 and Xcode's swift-format are already installed and run in check.sh.
Swift 6 strict concurrency is configured. Parallel work uses CostOfLife names and
Xcode 27; preserve that graph. Periphery's OSS repository is archived and its new
product needs a separate distribution/license decision.

## Goals / Non-Goals

Goals: explicit maintainability limits, strict syntax/style and semantic checks,
clean compiler evidence, local/CI parity, and no silent zero-file success.
Non-goals: changing product behavior, enforcing an arbitrary architecture, adding
paid services, running UI tests, or claiming complete dynamic dead-code detection.

## Decisions

Use existing SwiftLint and bundled swift-format, with no second formatter. Small
nested test configs change only fixture budgets; safety rules remain inherited.
The public regression boundary is the actual SwiftLint CLI on temporary source
files plus the analysis command and coverage checker. Expected limits come from
the delta spec, not values read back from implementation configuration.

Run an unsigned build-for-testing in a new .local-output directory for each
analysis run. This builds app, local SwiftPM modules and all test targets without
executing tests or touching a device. Preserve raw compiler logs for SourceKit
analysis. A coverage checker verifies all first-party compiled Swift files;
Package.swift is linted/formatted but is not an application compiler input.

Use unused_import for semantic checks. Evaluate unused_declaration against the
actual SwiftUI and test graph before adopting it; public exports, macros and
runtime entry points can need retention. Do not disguise heuristic findings as
whole-program reachability proof. Compiler diagnostics remain a separate gate.

Keep limits in .swiftlint.yml and child configs. Documentation explains counting,
strict warning behavior, trade-offs, and narrow justified suppressions. CI calls
the same lint and analysis commands and retains diagnostics on failure.

## Risks / Trade-offs

These thresholds are project policy, not Apple requirements. Split by real
responsibility instead of moving code into arbitrary extensions to fit a limit.
Nested declarations are not SwiftUI layout or if-statement nesting. A clean
semantic build costs more than lint; keep it a separate command and CI step.
Analyzer behavior depends on the selected Xcode/SourceKit; missing compile inputs
must fail rather than producing a misleading clean scan. SourceKit/dynamic entry
points still need code review and tests. Synthetic regression fixtures run only
in temporary directories and never ship in the application.
