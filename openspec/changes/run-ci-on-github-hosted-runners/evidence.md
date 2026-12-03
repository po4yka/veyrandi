# Hosted validation evidence

The audit used main revision `6ce16a496`. The [previous full run](https://github.com/po4yka/veyrandi/actions/runs/46592205093) spent 57 min 07 s on source and Release before preparation. The [proposal-only PR](https://github.com/po4yka/veyrandi/actions/runs/46607230021) took 26 min 52 s. These are measurements of the earlier workflow.

| Boundary | Observed check |
| --- | --- |
| SwiftPM timeout | A two-product package ran on Xcode 27.2. At the deadline, the report named one unfinished function and its second parameter case. The completed case, argument values, and raw messages were absent. A successful run and a run cancelled with SIGTERM left no report. An unrelated process and its file survived. |
| Main test plan | The selector read a real Xcode 27.2 Products directory with Veyrandi, Mac and StoreKit configurations. It selected the Simulator configuration with the eleven expected targets. |
| Platform analysis | The analysis suites passed 44 tests. An independent iOS job and a host job checked the same complete file union as local analysis. Each checked the compiler evidence for its selected platform. |
| Partial rerun | The finalizer tests exercised two attempts, artifact digests and member sets, producer identity, twelve receipts and coverage. A later cancelled producer invalidated its earlier successful result. All three finalizer tests also passed in a read-only Linux container. |
| UI timing | The input contains median durations for 117 methods from 394 passed observations in 51 iPhone UI logs. New methods receive the median known duration. These are local timings. |
| Native coordinator | The hosted input, coordinator, preflight and budget suites passed 110 tests. The product seal also passed on a fixed integration revision. |
| Project generation | Five XcodeGen tests passed, including stale output detection. A local copy comparison took 33.0 s with regular copies and 12.13 s with APFS clones. |
| Workflow syntax | Pinned actionlint and offline zizmor passed. ShellCheck and Ruff passed. |
| Repository checks | The portable lane passed locally. An independent Debian/Python 3.13 run passed all 234 selected Linux tests. The three package settings tests ran on macOS. GitLeaks reported zero findings across 4,184 commits. An incoming-range test also detected a committed and removed synthetic marker. |
| Swift package products | Swift 6.4.2 ran a real package from an empty scratch directory after restoration of only the exact Debug products. A new coverage report contained three files. For this small package the cold check took 138.57 s and the restored check took 13.73 s. |
| Artifact API | The Linux finalizer's download code verified the GitHub ZIP digest and member list of a retained artifact from run 46604822073. |
| Specifications | The strict change check passed. The repository check found zero blocking issues in 57 current items and 320 archived items. |

The [PR checks](https://github.com/po4yka/veyrandi/actions/runs/46623102521) passed on revision `c0b2cbb44` in 18 min 53 s. The repository job took 45 s. The Apple job took 17 min 36 s. In the [full run](https://github.com/po4yka/veyrandi/actions/runs/46623108215), the [Release step](https://github.com/po4yka/veyrandi/actions/runs/46623108215/job/142558372493) passed in 22 min 11 s. The earlier recorded Release step took 40 min 09 s on another revision. The [Mac analyzer](https://github.com/po4yka/veyrandi/actions/runs/46623108215/job/142558371908) found an unused import in a CLI test. After its removal, the test file compiled and the local semantic analyzer checked it with zero violations.

A local signed build with the native changes discovered 6,710 tests in eleven bundles. The E2E lane reported 17 passes and one unlock failure. The unit lane reported 6,129 passes and two orb test failures. The receipts retained the failed results.

Full hosted native timings, disk usage and snapshot comparison require the full hosted run. Run 46965718080 recorded scheme-run coverage for the unit lane (6296 tests passed): 0 of 5903 App lines, 0 of 3350 Widgets lines and 0 of 134 Share lines, because no hosted bundle launches the app. The owner removed the native coverage floor on 2026-12-03.
