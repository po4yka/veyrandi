## Local book startup

On an iPhone 17 Simulator with iOS 27.0, replace only the AI preferences database in a synthetic book with a nonempty directory. The app opened Overview and showed the difference for the month. Restore the database after the check. The SwiftData AI preferences test also observed a failed read and a successful save and read on the same store after repair.

In a fresh example, invoke the remote notification delegate and wait for its completion handler. The result was `noData`. The personal directory had no SQLite files before the call, after completion or after relaunch. The example still showed “Start with my data”. The registry test also checked read-only discovery before and after foreground creation.

## Month captions

Repeat the audit workload in Debug on the same Simulator. The book has 1,000 expenses in one month. Each run returned one caption.

| Months | Audit, one run | After, median of three runs |
| --- | --- | --- |
| 1 | 0.201 s | 0.179 s |
| 12 | 0.790 s | 0.147 s |
| 120 | 21.961 s | 0.148 s |

The sparse-history test covers the same calendar month in ten different years. Existing caption tests cover currency conversion, missing rates, rounding indicators, locale, transfers and future periods. On Overview, the September and October accessibility labels included their amounts. After Hide amounts, both labels contained only the month and year.

## Checks

- The first filtered `./tools/test-ios.sh unit` run passed 22 tests in the month caption, local registry, AI preference and review policy deletion suites.
- A second filtered unit run passed 39 tests in the AI router model, report totals, cutoff, ordering, exchange, comparison and month caption suites. The two runs both included the 11 month caption tests.
- SwiftLint and swift-format passed for the changed Swift files. Full repository lint stopped at the existing file length violation in `NativeAISettings.swift` (401 lines with a limit of 400).
- The notification check exercised the delegate on a Simulator. Physical-device timings and APNs delivery were outside this check.
