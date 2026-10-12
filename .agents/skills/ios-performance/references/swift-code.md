# Swift code

## Measure first

Find the hot path with the Instruments Time Profiler or CPU Profiler on a
release build. For a repeatable workload, an XCTest `measure(metrics:)` block with
`XCTClockMetric`, `XCTCPUMetric`, or `XCTMemoryMetric` gives a baseline. Package
tests run on the Mac, so their numbers compare runs only. Swift Testing has no
performance API.

## Exact financial arithmetic

`ExactDecimal` and `ExactRational` keep money exact
(`docs/numerical-contracts.md`). Do not replace them with `Double` or a rounded
intermediate for speed. Rational operands can grow through long chains of
operations; measure realistic chains with synthetic values and follow the
contract for normalization and rounding points. Compute a projection once and
reuse it, instead of recomputing totals in each view.

## Collections and values

- Arrays, dictionaries, sets, and strings copy on write. Mutating a shared copy
  inside a loop copies the storage; keep one owner, or use `inout`.
- Call `reserveCapacity` when the final count is known.
- In a hot loop, replace a linear `contains` or `first(where:)` on an array with a
  `Set` or `Dictionary` lookup. Sort once, not inside the loop.
- `lazy` avoids intermediate arrays in a chain that reads only part of the result.
- Creating `NumberFormatter` or `DateFormatter` objects per row is expensive. Keep
  one for each locale and configuration, or use `FormatStyle` values.

## Generics, existentials, and dispatch

- An `any Protocol` value uses a box and dynamic dispatch. A generic parameter or
  `some Protocol` lets the optimizer specialize the call for the concrete type.
- Specialization and inlining across a module boundary, for example from
  `VeyrandiCore` into `VeyrandiApplication`, need the callee body. `@inlinable`
  makes that body part of the module interface. Use it only for a measured hot
  path, and check the release build.
- `final`, `private`, and `fileprivate` let whole-module optimization replace
  dynamic dispatch with direct calls.

## Concurrency cost

An actor hop and a task have a cost. Do not split small synchronous work into
tasks. Keep UI state on the main actor and move only measured heavy work off it.
Use `swift-concurrency` for isolation and the Swift Concurrency Instruments
template to see task and actor activity.

## Sources

- Xcode 27.0 SDK: `XCTMetric.h`; `xcrun xctrace list templates`.
- [Improving your app's performance](https://developer.apple.com/documentation/xcode/improving-your-app-s-performance)
- [Writing high-performance Swift code](https://github.com/swiftlang/swift/blob/main/docs/OptimizationTips.rst)
