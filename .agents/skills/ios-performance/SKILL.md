---
name: ios-performance
description: Plan, measure, and verify Veyrandi performance work for app launch, field metrics, memory, networking, and Swift code. Use when a change targets speed, responsiveness, memory, or energy, or when a review needs evidence for a performance claim.
---

# Veyrandi performance

Performance work starts from a symptom and ends with a measurement. A code
pattern, a compiler setting, or a skill recommendation is not evidence of a
benefit. The rule in [Swift boundaries](../ios-build-test/references/swift-boundaries.md)
applies: measure a relevant workload, change one thing, and measure again.

## Procedure

1. State the symptom, the affected flow, and the person-visible result that must
   improve, for example time until Overview can be used after relaunch.
2. Record the configuration: build configuration, destination, OS version, and
   data volume. Debug builds and Simulator runs give relative results only.
3. Select the measurement from the routes below. Use synthetic data with a
   realistic size. Record a baseline before the change.
4. Make one change. Keep correctness, privacy, and accessibility rules in force.
   Exact financial arithmetic and the privacy cover are never trade-offs for speed.
5. Repeat the same measurement with the same configuration. Report the baseline,
   the result, the variance, and what the measurement does not cover.

Keep traces and logs in `.local-output/`. Use a dedicated Simulator, as
[ios-build-test](../ios-build-test/SKILL.md) states. Device measurements need an
explicit request, except for the light, the veil, and their motion
([physical device](../../../docs/testing.md#physical-device)). TestFlight, App Store
Connect, and Xcode Organizer metrics need an explicit request and access.

## Routes

| Question | Use |
| --- | --- |
| Launch, resume, first usable screen, MetricKit, signposts | [Launch and field metrics](references/launch-and-field-metrics.md) |
| Footprint, leaks, retain cycles, caches, images, widget limits | [Memory](references/memory.md) |
| URLSession cost, timeouts, connectivity, request metrics | [Networking](references/networking.md) |
| Hot loops, exact arithmetic cost, collections, generics, dispatch | [Swift code](references/swift-code.md) |
| View updates, identity, lists, hitches in SwiftUI | `swiftui-expert-skill` performance references and trace scripts; `swiftui-pro` for review |
| Motion smoothness and animation hitches | `ios-motion-review` |

## Product changes

A signpost, MetricKit consumer, or cache can change product behavior. Follow the
[development workflow](../../../docs/development-workflow.md) when its contract
changes. Reuse or extend coverage under [test value](../../../docs/testing.md#test-value)
and select checks through [local acceptance](../../../docs/testing.md#select-local-checks).
A new lane or threshold changes testing policy; state its device, configuration,
and tolerance in the change.

Signpost names and messages, logs, and traces must not contain amounts,
balances, rates, account names, identifiers, or credentials. Review any
diagnostic field and any data that leaves the device with
[ios-privacy](../ios-privacy/SKILL.md).

## Sources

Facts in the references come from the Xcode 27.0 SDK headers and Swift interfaces
(MetricKit, XCTest, Foundation, os, ImageIO), `xcrun xctrace list templates`, and
Apple developer documentation. Verify an API against the installed SDK before use,
and gate APIs newer than the iOS 27.0 deployment target with `#available`.
