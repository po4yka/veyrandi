# Skill evidence

Observed on 2026-10-12 with Xcode 27.0 (27A266a) and the iPhoneSimulator27.0 SDK.

## Source review

`levabond/ai-mobile-system-design-skills` (`40463ee`) has one Claude command.
`levabond/iOS-ai-performance-skills` (`4e294b9`) has 12 flat Markdown files
without a `name` field. Neither repository has a license, and both state that
they summarize books. No text from them is in this change.

Gaps against the current skills: launch and MetricKit field metrics; memory;
networking and Swift code performance. SwiftUI rendering, concurrency, and UIKit
topics were already covered or out of scope.

## API facts

- `MetricKit.swiftinterface`: `MetricManager` (iOS 27) with `metricReports`,
  `diagnosticReports`, `trackLaunchTask(id:onTrackingError:_:)`, and
  `logHandle(category:)`. `MXMetricManager.h` marks the subscriber API and the
  extended launch calls as to be deprecated; it states the 16-task limit, the
  main-thread rule, the first-scene start rule, and daily delivery.
- `XCTMetric.h` and `XCTMetric+UIAutomation.h`: `XCTApplicationLaunchMetric`
  with `waitUntilResponsive` (iOS 14), clock, CPU, memory, storage, and
  `XCTHitchMetric` (iOS 26). The Testing module has no performance API.
- `os`: `OSSignposter`; `os/proc.h`: `os_proc_available_memory` (iOS 13).
- `NSURLSession.h` and `NSURLRequest.h`: `waitsForConnectivity` (iOS 11),
  constrained and expensive access (iOS 13), `assumesHTTP3Capable` (iOS 14.5),
  task metrics (iOS 10), and the strong delegate reference until invalidation.
- `CGImageSource.h`: the four thumbnail keys.
- `xcrun xctrace list templates`: App Launch, Allocations, Leaks, Network,
  Swift Concurrency, SwiftUI, Time Profiler, CPU Profiler, and others.

A Swift snippet with each cited API typechecked with
`swiftc -typecheck -target arm64-apple-ios26.0-simulator -swift-version 6`. The
first run showed that the iOS 26 extended launch calls take `MXLaunchTaskID`;
the reference states this. The XCTest snippet typechecked against the platform
XCTest framework.

All cited Apple and Swift URLs returned HTTP 200. Apple's launch sequence page
describes prewarming without an OS version, so the reference states no version.

## Observed checks

- `./tools/verify-skills.py` passed with 35 skills.
- `python3 -m unittest tools.tests.test_skill_integrity` passed.
- `git diff --check` passed for the changed paths.
- `./tools/openspec.sh validate add-ios-performance-skill --strict --no-interactive`
  passed, with `skip_specs: true`.
- An isolated export of `HEAD` plus only this change ran `./tools/check.sh`,
  which passed. Production line coverage was 93.13%, and the floor is 93.08%.

## Scope and limitations

This is skill and documentation work. Production TDD is not applicable; no app
or tool behavior changed. No measurement of Veyrandi itself ran. Concurrent
mockup work in the shared checkout was preserved and is not part of this change.
