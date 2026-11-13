# Launch and field metrics

## What a launch includes

A cold launch starts a new process. A warm launch reuses system caches. A resume
returns a suspended app to the foreground. Depending on device conditions, the
system can prewarm the app: it creates the process, loads linked libraries, and
suspends the process before any app code runs. A timer that starts at process
start can then report a misleading duration. Use the tools below instead of
custom timestamps.

The person sees the launch as complete when Overview can be used. Veyrandi work on
that path includes Geist registration (`VeyrandiTypography.register`, which calls
`CTFontManagerRegisterFontsForURL`), store opening and projection loading after
persistence exists, and the first Overview render. A relaunch starts on Overview
with amounts shown (`docs/architecture/application-structure.md`). The privacy
cover appears at once when the scene becomes inactive (DESIGN.md section 12); do
not delay or remove it to improve a launch or resume number.

Keep work that the first screen does not need off the launch path: network
reads, rate refreshes, index builds, and large file reads. Start them after the
first usable frame, with an owner and a cancellation policy.

## Measure locally

- **XCTest:** `XCTApplicationLaunchMetric()` measures launch in a UI test target
  with `measure(metrics:) { app.launch() }`. `init(waitUntilResponsive: true)`
  (iOS 14) measures until the app responds to input. Swift Testing has no
  performance API; use XCTest for measured tests.
- **Instruments:** the App Launch template shows process, runtime, and first-frame
  phases. Record from the command line with
  `xcrun xctrace record --template 'App Launch' --device <udid>
  --output .local-output/traces/launch.trace --launch -- <app>`. Put `--launch`
  last: the words after `--` are the command to launch. Make the output folder
  first.
- **Signposts:** `OSSignposter` intervals mark app phases in Instruments Points of
  Interest. Names are `StaticString`; keep values out of interval messages.

Simulator launch times depend on the Mac. Compare runs on the same Simulator and
Mac only, and report device timing as not measured unless a device run is authorized.

## Field metrics (MetricKit)

MetricKit reports metrics and diagnostics from devices in normal use. Delivery is
not guaranteed; the SDK states that metric payloads arrive at least once per day
when conditions permit.

| Deployment | API |
| --- | --- |
| iOS 27 | `MetricManager` (Swift). `metricReports` and `diagnosticReports` are `AsyncSequence` values. `trackLaunchTask(id:onTrackingError:_:)` (`@MainActor`) adds extended launch work. `MetricManager.logHandle(category:)` gives the log for `mxSignpost` |
| iOS 26 | `MXMetricManager` with an `MXMetricManagerSubscriber`; `extendLaunchMeasurement(forTaskID:)` and `finishExtendedLaunchMeasurement(forTaskID:)` (iOS 16) take an `MXLaunchTaskID(rawValue:)` value. The iOS 27 SDK marks these as to be deprecated in favor of `MetricManager` |

The first extended launch task must start before `sceneDidBecomeActive` for the
first scene. A new task must start before the last open task ends. The limit is
16 tasks, and the calls run on the main thread. Use them only for work that the
person waits for.

Launch metrics include time to first draw, optimized time to first draw, resume
time, and extended launch. Other metrics cover hangs, hitches, peak and suspended
memory, CPU, and disk writes. The iOS 27 diagnostic reports include hangs,
crashes, CPU exceptions, disk-write exceptions, memory exceptions, and launch
diagnostics, with call stacks.

Reports stay on the device unless the app sends them. Sending reports is
diagnostics collection: it needs a product decision, an `ios-privacy` review, the
privacy manifest and App Privacy answers, and disclosure. One MetricKit consumer
exists: `NativeDiagnosticsSubscriber` in `App/NativeDiagnosticsComposition.swift`. It receives
`MXDiagnosticPayload` values and passes their JSON to `NativeDiagnosticsStore`, which keeps them
only while Diagnostics is on. Do not add a second consumer. Handle each payload as
[ios-privacy](../../ios-privacy/SKILL.md) states. Xcode Organizer and App Store
Connect metrics need a distributed build.

## Sources

- Xcode 27.0 SDK: `MetricKit.swiftinterface`, `MXMetricManager.h`,
  `MXAppLaunchMetric.h`, `XCTMetric.h`, `os.swiftinterface`.
- [About the app launch sequence](https://developer.apple.com/documentation/uikit/about-the-app-launch-sequence)
- [Reducing your app's launch time](https://developer.apple.com/documentation/xcode/reducing-your-app-s-launch-time)
- [MetricKit](https://developer.apple.com/documentation/metrickit)
