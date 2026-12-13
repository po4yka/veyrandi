## Context

The public read and commit contracts span SwiftPM, both app targets and extensions. Several screens own repeated orchestration and some tests depend on transitive imports.

## Goals / Non-Goals

Protect stored values, exact money, approval limits and replay across platforms. Keep the current product scope and pre-release formats.

## Decisions

Use typed projections and a single writer per transaction. Application owns authorization and the retry decision. Adapters own file and provider formats. A view owns a selection and sends navigation intents to a parent. Derive shared outputs from one revision before display. Validate shared source coverage at the build graph boundary.

## Risks / Trade-offs

A wider fast path can miss cross-record invariants. Compare with full validation and keep the full path for unproven cases. Exercise actual file failures, SwiftData reads, receipt replay and route transitions. Use isolated test stores. Keep original checks and run package, platform and CI validation.
