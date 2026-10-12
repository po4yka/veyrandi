# Design

## Decisions

Write original project text. Do not copy or paraphrase the unlicensed source
repositories. Take API facts from the installed SDK and link Apple and Swift
primary sources in each reference.

The skill is a procedure, not a set of optimizations: state the symptom, record
the configuration, measure a baseline, make one change, and measure again. This
extends the existing rule in the Swift boundaries reference. Simulator and Debug
results are relative only; device and distribution metrics need authorization.

Project documents keep their decisions. `currency-rate-integrations.md` owns the
transport rules. `numerical-contracts.md` keeps exact arithmetic. DESIGN.md owns
the privacy cover and widget content. `storage-and-sync.md` owns data access.
The references link to these owners and do not restate other rules.

MetricKit changes in the iOS 27 SDK. `MetricManager` adds `AsyncSequence`
reports and `trackLaunchTask`. The `MXMetricManager` API is marked as to be
deprecated. The deployment target is iOS 26.0, so the reference names both APIs
and the availability boundary. A MetricKit consumer is diagnostics collection
and needs a product contract and a privacy review.

Existing routing skills (`ios-build-test`, `ios-privacy`) receive one link each.
SwiftUI rendering and concurrency stay with `swiftui-expert-skill`, `swiftui-pro`,
and `swift-concurrency`.

## Validation

Typecheck every cited API spelling against the iOS 27.0 Simulator SDK with an
iOS 26.0 target. Check that each cited URL resolves. Run the skill verifier, the
integrity tests, and the repository gate.

This is a skill and documentation change. Production TDD does not apply; no
app behavior or tool behavior changes.
