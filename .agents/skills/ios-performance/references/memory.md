# Memory

## Measure

- **Xcode:** the memory gauge in the Debug navigator gives the footprint trend.
  The Memory Graph Debugger shows live objects and reference cycles.
- **Instruments:** Allocations shows growth by type and call stack; mark
  generations around a repeated flow, such as opening and closing a sheet. Leaks
  finds unreachable cycles. Record a running app on a Simulator with
  `xcrun xctrace record --template Allocations --device <udid> --attach <app name>
  --output .local-output/traces/allocations.trace` (or `--template Leaks`).
  `record` needs a target (`--attach`, `--launch`, or `--all-processes`); make the
  output folder first.
- **XCTest:** `XCTMemoryMetric` measures physical memory around a block or for an
  application in a UI test.
- **Runtime:** `os_proc_available_memory()` (iOS 13) returns the remaining headroom
  of the process. Use it for diagnostics, not as a product rule.

A repeated flow that returns to the same screen must return to about the same
footprint. Growth after each repetition is a defect to explain.

## Lifetime and cycles

- A closure that `self` stores and that captures `self` strongly forms a cycle.
- An unstructured `Task` keeps its captures alive until it ends. Give it an owner
  that cancels it, or use the SwiftUI `.task` modifier, which ends with the view.
- A loop over an `AsyncSequence` inside a task keeps the task and its captures
  alive until the sequence ends or the task is canceled.
- A custom `URLSession` keeps a strong reference to its delegate until the session
  is invalidated. See [Networking](networking.md).

For isolation and cancellation rules, use `swift-concurrency`.

## Caches and data volume

Every cache needs a bound, a key, and an eviction rule. `FXMemoryCache` is the
reference: bounded, least recently used, and limited to the process
(`docs/currency-rate-integrations.md`). `NSCache` evicts under memory pressure,
but its limits are hints, not guarantees.

Do not load the complete ledger history to draw one screen. Read projections or
pages through the persistence adapter (`docs/architecture/storage-and-sync.md`).
Measure with a synthetic history of the size the feature contract states.

## Images and widgets

A decoded bitmap needs about width × height × 4 bytes, whatever the file size.
For large source images, create a smaller image with ImageIO:
`CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize`
(the display size in pixels), `kCGImageSourceCreateThumbnailFromImageAlways`,
`kCGImageSourceCreateThumbnailWithTransform`, and
`kCGImageSourceShouldCacheImmediately`.

App extensions, such as widgets, have much smaller memory limits than the app.
Keep timeline entries small and prepared; do not load stores or large images in
the widget process beyond the content that DESIGN.md section 16 defines.

## Sources

- Xcode 27.0 SDK: `os/proc.h`, `CGImageSource.h`, `XCTMetric.h`, `NSURLSession.h`.
- [Gathering information about memory use](https://developer.apple.com/documentation/xcode/gathering-information-about-memory-use)
- [Reducing your app's memory use](https://developer.apple.com/documentation/xcode/reducing-your-app-s-memory-use)
