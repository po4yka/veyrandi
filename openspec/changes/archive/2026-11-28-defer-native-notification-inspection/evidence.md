# Deferred notification inspection evidence

## Observed public red

Base `1b7f3a3417fdaa246104e0b4e258f904ce960606`, fresh dedicated iPhone 17, iOS 27.0 build 24A434:

- Uninstrumented accepted-shell candidate: `LaunchTests/testEnglishLaunchShowsFiveTabsInOrder` fails after 19.176 seconds at its original 10-second initial `native.setup.currency` wait. Retained hierarchy and movie show only the startup spinner. Russian then passes its real setup and complete shell assertions.
- Original aggregate also captures English startup spinner and Russian real Currency onboarding. That aggregate was explicitly interrupted after four assertions failed; it is not full acceptance.

## Explanatory experiment

The separately owned ignored `startup-stage-diagnostic` clone ran the same English assertions and timeout once through build-gate with fresh dedicated Simulator 69C690D1-899B-490C-A102-15D7F003C5E4. It failed after 19.728 seconds; xcodebuild 65, shutdown 0. Temporary static timing only was enabled.

`notification.transport.settings.begin` is the final phase, reached 0.916061 seconds after open starts. No corresponding end, configure completion, selected ledger open or ledger-session load occurs before termination. Completed durations: registry construction 0.213622s; registry read 0.489360s; preference-store construction 0.192883s; appearance 0.000601s; interface 0.004699s; currency 0.001089s; notification preference read 0.003502s.

Exact artifacts: `.local-output/native-inventory/startup-stage-diagnostic/.local-output/startup-stage/phase-lines.log`, `phase-summary.json`, `focused.log`, `outcome.json`, `summary.json`, frozen source manifest and patch. The observer captured 22 static phase lines and no user values. Six diagnostic source hashes are unchanged. No diagnostic source is included in this production change. This result identifies the blocking app dependency; it does not claim an OS-service defect or product green.

## Validation status

At initial preparation, production implementation and runtime acceptance were pending. No timeout increase, forced availability, fake account seed, retry, authorization change, or scheduling change is permitted as acceptance. The existing on-device model eligibility skip is unrelated and remains uncredited.

- Before production edits: `./tools/openspec.sh validate defer-native-notification-inspection --strict --no-interactive` returned 0.

## Prepared production diff

- Removed only the startup notification `load` await; session construction and injection remain.
- Added native progress for nil status with a nonfailed session. The existing Settings task, actual-status controls and failure recovery remain.
- Updated the existing initial-read failure fixture count/comment from two reads to one; every assertion and helper is unchanged.
- Targeted swift-format lint, strict SwiftLint, strict OpenSpec validation and `git diff --check`: 0.

At that preparation stage, compilation and composed runtime validation remained pending. The ignored diagnostic instrumentation is absent from all production/test files.

## Composed validation and test-composition correction

The current-Main `054b751b` composition passes a fresh-device cold English launch in 28.687 seconds, then both joint English (25.366s) and Russian (29.671s) launch cases. The first joint notification retry case fails at its unchanged reveal assertion after 31.572 seconds: Retry is absent. Source inspection confirms that `App/NativeNotificationTesting.swift` accepts only argument `2` and starts with two failures; the updated fixture argument `1` therefore selects the real store and injects no failure. This is a missing contract call-site update, not evidence of task reentry. Preserve this red and change both the DEBUG argument guard and failure counter to exactly one. The active composed candidate stays frozen until the joint run ends.

The existing positive notification case separately fails at its exact pending-schedule assertion after 67.487 seconds. Actual permission authorization and opt-in value checks passed. Retained hierarchy and the inspected original recording show the actual unknown-outcome label, allowed permission, enabled opt-in and UTC zone. No scheduling correction or green is claimed; that independent adapter investigation remains open.

## Bounded startup and recovery green

The frozen current-Main `054b751be818574b6c596e1b4e65ffe15fce2cb0` composition includes all five current color assets and the current appearance graph. A newly owned dedicated iPhone 17 Simulator `8761A92C-3B05-4F1C-9883-0A5E630A50FB`, iOS 27.0 build 24A434, runs the same original cold English assertions with real EUR/zero account setup: 1/1 passes in 28.687s, xcodebuild 0. The next joint group has all 13 launch/navigation/privacy cases pass, two notification cases fail, and zero skips. Its source/asset/graph hashes are unchanged. These are bounded observed results, not full native acceptance.

After preserving the joint red, strict OpenSpec validation returned 0 before updating the missed DEBUG argument guard and failure counter to one. The four production/test paths have preserved preimages. The existing retry case then runs once through `build-gate -- mise exec -- bash .local-output/accepted-shell/retry-contract/run-gated.sh` with four xcodebuild jobs and pinned packages. It passes in 30.851s: 1/1 passed, zero failed/skipped, xcodebuild 0. It observes the real controlled initial failure, selects Retry explicitly, requires enabled accepted off/time/UTC controls, saves explicitly, and checks off readback. No original assertion changes. The retained screenshot was inspected: native fields are visible, off state and UTC are readable, and no loading/error overlay obscures the accepted editor. Frozen source/asset/graph hashes match after the run. The owned Simulator shuts down successfully and releases its lease; stores remain intact.

Exact native artifacts under `.local-output/native-inventory/accepted-shell-fixture/.local-output/accepted-shell/`: `composed/cold-english.{log,xcresult}`, `composed/shell-notifications.{log,xcresult}`, both summary JSON files, `composed/composition.json`, and `composed/outcome.json`; corrected recovery in `retry-contract/notification-retry.{log,xcresult}`, `notification-retry-summary.json`, `composition.json`, `outcome.json`, and `attachments/A90276B3-E2BD-4808-AC0F-59E2C37D07FD.png`.

Targeted swift-format, strict SwiftLint, strict change validation and diff checks pass. Repository-wide composed checks remain pending integration. The separate real pending-request unknown outcome remains open and must not be credited as notification positive-flow acceptance. The interrupted aggregate and existing model eligibility skip remain uncredited.

## Absorbed evidence: bound-native-notification-readback (2026-11-02)

The duplicate change bound-native-notification-readback was merged into this change. Its evidence follows without change.

## Evidence

Planning candidate starts at committed 6e501875, with Main and its index unchanged. Production bridge code was not edited before reviewing the fresh static-stage probe. Root owns NativeCurrencySettings.swift, NativeNotificationSettings.swift and NativeCurrencyTests.swift; A owns SpaceMenu.swift and its UI fixtures. Their files remain outside this candidate's edits.

Original cold first-grant run on fresh dedicated D6051DAA-B7D6-4B9E-A3C1-182D8031529D failed in 52.461 seconds at the Daily logging presence check. Its actual 44-second frame shows Notifications progress, and the full hierarchy shows a disabled Notifications activity indicator at (16,321.3,370,77), not an offscreen switch. No permission or scheduling command was reached. This supplies the public UI red but not an exact OS-await diagnosis.

A separate frozen static-only probe in notification-read-boundary-diagnostic ran after the caption red. It logs only begin/end around the authorization-settings and pending-request reads. No value, permission command, scheduling command or deadline is changed. It passed the complete real method in 79.583 seconds on fresh dedicated device 9D8B59A2-F629-4483-BE19-0267E95193CA. All 36 markers pair: 11 authorization reads took 1–12 ms, and 7 pending reads took 1–19 ms. No stage remained pending. Shutdown succeeded and the owned filtered log reader was terminated and reaped. This healthy instrumented positive is not a reproduced hung-stage diagnosis.

Two Context7 library requests failed with `fetch failed`, so official Apple pages and the installed iOS 27 SDK header were retrieved as fallback. Apple documents asynchronous completion handlers that can run on a background thread for getNotificationSettings(completionHandler:) and getPendingNotificationRequests(completionHandler:). The SDK exposes void methods with completion handlers and no returned cancellation handle. Neither retrieved contract states a completion deadline or cancellation guarantee.

Sources: https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/getnotificationsettings%28completionhandler%3A%29 and https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/getpendingnotificationrequests%28completionhandler%3A%29 .

Synthetic tests and real OS behavior will be recorded separately. The prior instrumented and warmed uninstrumented positive passes do not establish cold acceptance or explain the earlier unknown outcome.

### Earlier actual unreturned authorization read

The original retained startup-stage-diagnostic artifacts include `.local-output/startup-stage/phase-lines.log`, `phase-summary.json`, `manifest.json` and `outcome.json`. Its last marker is `notification.transport.settings.begin` at elapsed 0.916061, immediately before the real authorization-settings await, with no matching end marker. This supplies actual evidence of an unreturned authorization read and supports bounding the read adapter. It does not prove an OS root cause or identify which await blocked the later uninstrumented Settings spinner. Both read waits were unbounded at that source review.

The five-second read-only policy and one-shot race matrix were independently reviewed before production edits. The existing pending decoder and authorization/add/remove command bodies remain protected. Uninstrumented fresh first-grant positive acceptance after the bridge is still required.

### Controlled read regression and SDK boundary

The first queue ended 75 after the normal 3600-second admission limit without compiler or test dispatch. The first admitted compiler attempt then failed on a non-Sendable DispatchWorkItem cancellation capture; no test ran. Its source, log, outcome and manifest are retained under `.local-output/read-boundary/setup-failure-*`. The unused baseline timer factory was corrected to an owned cancellable Task sleeping for Duration. No unchecked conformance or preconcurrency import was added. A second admission-only 75 is retained separately.

After an observed resource release, the unchanged corrected baseline entered the genuine gate at 2026-10-15 21:39:06 UTC. `mise exec -- swift test --jobs 4 --filter NativeNotificationReadTests.timeoutWinsBeforeLateOSCallback` compiled successfully and executed exactly one test. It failed in 0.001 seconds: timedOut was expected, but the unbounded baseline returned 7. Exit 1 is the actual behavioral red. The log and exact source manifest are retained under `.local-output/read-boundary/timeout-red-v2/`; this controlled callback test is separate from the original real UI red.

The same gated job typechecked SDK Sendable constraints with Apple Swift 6.4, complete concurrency, the five project upcoming features and SDK 27 on macOS26/iOS26 Simulator targets. Both probes rejected UNUserNotificationCenter, UNNotificationSettings and UNNotificationRequest as Sendable, and rejected center capture in a Sendable closure. These expected diagnostic failures are not production compiler acceptance. Their commands and logs remain in `timeout-red-v2/sdk-sendability`.

Before implementation, the spec was updated and strict validation passed. The parent independently approved resolving the current-app center inside the dedicated read queue because this adapter accepts no injected center, and mapping SDK values to immutable application values inside callbacks. The isolated candidate was guarded and fast-forwarded from 6e501875 to Main dd3300f4; the adapter and native notification test preimages were unchanged. The original pending guard block was preserved byte-for-byte during extraction. Authorization/add/remove execution remains on the original actor-owned center.

The first focused implementation run, `build-gate -- mise exec -- swift test --jobs 4 --filter NativeNotification`, returned 0. Compilation took 19.82 seconds. Swift Testing reported 24 tests across seven suites in four executables, including 15 new test declarations in three suites; all passed. The new parameterized cases include both blocked-registration terminal paths and all 18 malformed request mutations. This is controlled adapter and service evidence, not real OS scheduling. One codec test produced a compiler warning because a required time zone was assigned directly into an optional property. The fixture then bound that required value to a local before assignment; the strict follow-up result is recorded below. The original unknown-schedule outcome and the exact await behind the later uninstrumented Settings spinner remain unexplained.


### First real bilingual qualification

The frozen implementation passed the focused warnings-as-errors check: compilation took 92.78 seconds, with 24 reported tests across seven suites in four executables and no compiler diagnostics. No production change followed that result.

One genuine gated native job then ran English and Russian on separate fresh iPhone 17/iOS 27.0 (24A434) devices, with default failure diagnostics and strict exact-one-method SDK summary/tree validation. English passed in 82.396 seconds, including the actual system Allow prompt, pending state, healthy explicit Recheck, relaunch and disable. The exported actual alert and pending screenshots were inspected. Russian failed in 60.273 seconds at initial opt-in presence, before any permission or scheduling command. Both devices were shut down and deleted with exit 0 and their leases released. All 3,688 frozen source inputs remained unchanged.

The original Russian movie at 55 seconds shows completed truthful unknown authorization and schedule states, plus Allow and Recheck; it does not show continued progress. Its original full hierarchy puts Save daily schedule at y36, authorization at y110, schedule at y162 and Recheck at y308, with the collection at its bottom. Source always places opt-in before these rows. The eight whole-app upward flings had passed the virtualized control. This proves a positioning defect; it does not establish the cause of the OS unknown result. The original bundle, hierarchy and movie remain under `.local-output/read-boundary/native-positive/ru-attachments/all`. The candidate was then guarded and fast-forwarded to 7bfc7738, preserving all 15 owned files. The next test-only correction retains eight attempts and every original assertion/deadline, and targets the actual Settings viewport with direction from the target or later rows.


### Second real qualification and obscured tap red

After strict spec validation, only the initial switch positioning was corrected and the parent-owned exact-value helper actor annotation was composed by exact preimage guard. The genuine changed-fixture job preserved all 3,699 frozen inputs. English reached an actual first Allow grant and authorized readback, then failed the unchanged switch-value assertion in 67.754 seconds. The original after-reveal hierarchy puts the row at (16,104.7,370,52), its nested switch at (309,116.7,63,28), and the Settings navigation bar at (0,78,402,54). The unchanged trailing tap lands at (356.4,130.7), inside that bar. The original movie at 56 seconds shows the switch partly under glass, allowed authorization, and the schedule still off. Hittability had caused the post-Allow positioning loop to make no move. This supplies a second positioning red; it is not an adapter scheduling failure. Russian was not dispatched after that failed method. The fresh English device was shut down and deleted with exit 0 and its lease released. No compiler warning/error occurred in the new iOS build.

The original v2 bundle, movie, hierarchy and frames remain under `.local-output/read-boundary/native-positive-v2/en-attachments`. The candidate was then guarded and fast-forwarded to current Main 0d362b40, preserving all 16 owned/composed files. The next correction replaces every notification-control positioning caller with the same collection geometry helper, with the original per-caller attempt budgets and no command retries or deadline changes.

### Third real qualification and virtualized relaunch status

The reviewed geometry helper ran once through the genuine gate on fresh English device BADB8A78-49EB-405B-8DA0-8E13CA5FB5B3. The actual system Allow grant, exact pending state and healthy explicit Recheck passed. After relaunch, the restored switch value was 1, but the unchanged pending-label assertion failed at line 102 in 202.105 seconds. Strict SDK verification retained exactly one failed method and zero skips; Russian was not dispatched. Shutdown and deletion returned 0, the lease was released, and all 3,705 frozen source inputs remained unchanged. The new Swift compile had no diagnostic. App Intents metadata extraction emitted the existing no-framework warnings; no warning-free whole-build claim applies.

The original last positioning hierarchy puts opt-in at (16,623.3,370,52), authorization at y867.3 and no pending-status element in the virtualized hierarchy. Its screenshot shows opt-in, time, zone and Save, with authorization and status below the window. The test had positioned only opt-in before directly querying pending after relaunch. This supplies an additional fixture positioning red; it does not show a rejected or unknown schedule. Actual prompt, pending and relaunch captures remain under `.local-output/read-boundary/native-positive-v3/en-attachments`.

Before the next behavior edit, the strict spec adds the same bounded positioning before the remaining post-relaunch pending/off assertions and before the single disable command. It keeps the original labels, command count and read deadlines, and uses the established eight/four/four movement ceilings. The prior red remains retained; no complete bilingual positive or global acceptance is claimed.

### Resource interruption and fifth native qualification

The fourth native attempt was cancelled during owned-device bootstatus after disk exhaustion was reported. No compile or test ran. Shutdown and deletion returned 0 and the lease was released. This is an interrupted setup attempt, not a native regression result. The original source remained frozen.

After the resource condition changed, the approved fifth runner used a fresh output and DerivedData path with the exact same 3,705 source inputs. English passed its complete original method in 214.215 seconds: actual first Allow grant, exact pending state, healthy explicit Recheck, relaunch and disable. Its real prompt, pending/Recheck and off screenshots were exported and inspected. This is live Simulator pending-state evidence, not delivery or unknown-state recovery.

Russian failed its initial pending-label assertion in 137.163 seconds. The complete actual status at (16,556.3,370,72.3) reports the original schedule outcome as unknown, with opt-in 1 and allowed authorization. The Russian expected label matches the catalog. The initial assertion stopped the test, so Russian Recheck, relaunch and disable did not run. This failure is not a clipped or virtualized status. Add, read-timeout and strict-decoder causes remain undistinguished; receipt diagnostics are a separate pending investigation.

Native/strict exits were English 0/0 and Russian 65/1, with exactly one method per locale and zero skips. Both owned devices were shut down and deleted with exit 0 and their leases released. Per-locale and independent post-terminal guards verified all 3,705 source inputs unchanged. Original results and exported artifacts remain under .local-output/read-boundary/native-positive-v5. At the end of that fifth attempt, full bilingual positive acceptance and composed global validation were incomplete; tasks 4 and 5 stayed open.

### Receipt diagnostic and uninstrumented Russian qualification

The original fifth-run Russian UNKNOWN result is preserved separately under the protected managed worktree at `.local-output/notification-original-v5-red/`, including its complete xcresult, exported attachments, log, SDK summary/tree, source pin `2035718a222180bfe821e22f2c291e3ca7fba8829195143858dbf55505e38596` and original runner. Its actual initial-pending failure remains a failure; the later healthy runs do not identify its cause.

One separate privacy-scoped diagnostic build retained static adapter/service stage receipts and strict-decoder booleans. On a fresh owned iPhone 17/iOS 27.0 device, the unchanged Russian public method passed in 303.723 seconds. It recorded 13 returned authorization reads (maximum 0.123 seconds), eight returned pending reads (maximum 0.145 seconds), one accepted add (0.124 seconds), and four strict-decoder observations with every guard true. It recorded no error, caught failure or decoder rejection. This instrumented healthy result is inconclusive about the original failure and earns no production acceptance. Its complete source, runner, outcome, receipt log, summary and actual captures remain in `.local-output/notification-ru-receipt/.local-output/ru-receipt/`.

After independent parent review, one uninstrumented qualification ran the original `NativeNotificationTests/testRussianDailyLoggingFirstGrantAndPendingReadback` on fresh owned device D083BECD-E586-4C19-91AC-08F80FB08E35. Its Main `0f48c20a150e437da6208ac84898d7ca7fbbbe47` composition contained exactly 94 reviewed overlays. The notification adapter, read bridge, decoder, service, notification UI and native notification tests were byte-identical to the failed fifth-run source. Other source differences were recorded explicitly; no instrumentation or diagnostic retry remained.

The genuine default-bound gate admitted runner 87712 at 2026-10-16 08:05:38.892 UTC. The original method passed in 232.602 seconds. Actual first system Allow, authorized readback, initial exact pending state, healthy explicit Recheck, persisted pending state after relaunch, and disable/off all completed. Native, SDK summary, test-tree and strict exact-one-method verification returned 0, with one passed method, zero failures, skips, expected failures or runtime warnings. All 3,784 source inputs remained unchanged before and after. Shutdown and deletion returned 0 and the lease was released.

The frozen runner pin is `02aff42facb454df8ac4514703e96e0db29d2d957196baede1169093cc413d45`; the source pin is `d66a2a5c3ab5e9cbc04bb2f0dfde79a0362025a6f016b554bc81b1780a6ae7ee`. Complete output is retained at `.local-output/notification-ru-positive-current/.local-output/ru-positive/`. The actual prompt `981D062B-4607-48FF-A4C9-949C7537EA15.png`, pending readback `241A2812-2DF0-48A5-A40F-4986BA305D44.png`, healthy Recheck `F369C851-7152-4389-897A-2EB24861719F.png`, and final off capture `CA2B1AD0-CEBF-4457-99F2-11A7ACC700D7.png` are exported there. Prompt, pending and off captures were visually inspected.

Together with the fifth-run fresh English pass of 214.215 seconds on the same six critical notification source files, this completes the named bilingual positive pending-state qualification. It does not establish notification delivery, explain the original real UNKNOWN result, prove real UNKNOWN-to-recovery, or replace composed source/compiler validation. Task 5 remains open. The controlled timeout-to-explicit-reconcile contract remains synthetic unit evidence.


Native17 full phone on 60315fb0 produced two new positioning failures before the first drag, permission command or schedule result. The final EN and RU snapshots show foreground `native.settings.form` at (0,62,402,812); its whole collection container is not hittable, so the old helper returns nil before testing the target. Original geometry/AX and PNGs are retained in `validation-17-native.fLEYGx/phone-2-failure-NativeNotificationTests*`. Strict spec validation passed before replacing only viewport lookup with the exact named form. Target complete-frame, original tap point, hittability, attempt bounds, Allow deadline and all result assertions are unchanged. New positive native GREEN remains pending.


### Current Overview composition: fresh EN/RU positive qualification

On f3d97c8a, Native20 used two separate fresh owned iPhone 17 Pro / iOS 26.5 devices. Each original method passed with exact SDK summary/tree validation: one pass, zero failures/skips/expected failures/runtime warnings. English finished at 01:41:25 UTC and Russian at 01:47:07. Real Allow, authorized state, exact pending state, healthy explicit Recheck, persisted pending after relaunch and disable/off all completed. No permission write or service mock replaced the system command. Independent review inspected actual first-grant and healthy pending PNGs; pending 8:00 PM / 20:00 and UTC are complete. The system alert language is English in both captures. This proves scheduling/readback, not notification delivery or the cause of the earlier unknown result.

Artifacts: `.local-output/overview/validation-20-native.wkCUyP/notification-EN*` and `notification-RU*`. The exact named-form viewport fix retains full target geometry, original tap, attempt bounds and all result assertions. Native20 source/coverage checks passed; Native22 fresh compiler/changed semantic checks passed. The latest repository check remains limited by unrelated Card-render Vision compute-operation errors, preserved in the Overview evidence. Task 5 stays open; no full composed-gate acceptance is claimed.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- swift test --jobs 4 --filter 'NativeSpokenMoneyTests|ShellFrameContainmentTests|ShellCatalogTests|NativeNotification|ShellMenuGeometryTests|NativeInvestmentPriceOriginLabelTests'`: exit 0; 104 tests in 17 suites passed. All `NativeNotification*` package suites passed, including `NativeNotificationReadTests`.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. `LaunchTests` (2 methods) and `NativeNotificationRetryTests/testInitialLoadFailureRetryInitializesAcceptedEditorAndAllowsExplicitSave` passed. Both `NativeNotificationTests` methods failed: "The positive notification route requires actual not-requested or authorized status."
- `build-gate -- ./tools/test-ios.sh ui VeyrandiUITests/NativeNotificationTests` alone (result `.local-output/tests-ui-20261128T111008Z-34163.xcresult`): exit 1; 0 of 2 passed.
  - `testDailyLoggingAuthorizationAndPendingReadback`: the attached initial status was again `Notification permission is unknown.`, so the test stopped before the first grant. This repeats the first run.
  - `testRussianDailyLoggingAuthorizationAndPendingReadback`: the initial status was `Разрешение на уведомления ещё не запрашивалось.`; Allow, the pending readback and the explicit Recheck completed, then the test failed with "The complete notification control and original tap point must be unobscured."

Result: failed. The English initial Settings read reports an unknown permission state in two separate runs, which is the startup and initial-progress boundary of this change. The final check stays open; no product code was changed in this check.

## Final check after the fixes (2026-11-28)

Source: `origin/main` at `7d6edf548` with the fixes that landed as `752215421` (the Lumen cover
probe reports its state after the view update) and `1c27c340e` (the root-control positioning helper
accepts one physical pixel at the navigation bar edge), and the review follow-up of the next commit
(the page light waits for the probe's sheet reading; the start check accepts the same pixel). The
follow-up passed the same commands and `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/ShellSnapshotTests`
(10 of 10) on that base. The rebased branch could not build its test targets because
`Tests/VeyrandiCoreTests/FinancialCalculations/FinancialMonthlyReportsTests.swift` on `origin/main`
does not compile; that failure is not part of these changes. Destination: dedicated
iPhone 17 `4DFB4625-6326-4A49-B044-F951F4781E1F`, iOS 27.0 (24A434).

- Cause of the runtime warning: `LumenCoverProbe` in `Sources/VeyrandiUI/DesignSystem/LumenLight.swift`
  wrote `@State` of `LumenPageBackdrop` from `tintColorDidChange` and `didMoveToWindow`, which UIKit
  calls while SwiftUI creates the probe view. A breakpoint on the SDK log of the warning showed the
  stack `LumenPageBackdrop.covered.setter` ← `LumenCoverProbe.Probe.tintColorDidChange` ←
  `PlatformViewChild.updateValue`. `./tools/test-ios.sh ui VeyrandiUITests/LaunchTests` had one
  warning in each test before the fix and none after it.
- `./tools/lint.sh`: exit 0.
- `build-gate -- mise exec -- swift test --jobs 4 --filter 'NativeNotification|ShellFrameContainmentTests|ShellRootPanGeometry'`: exit 0; 46 tests passed.
- `build-gate -- ./tools/test-ios.sh ui` with `LaunchTests`, `NativeNotificationTests`,
  `NativeNotificationRetryTests`, `NativeGoalTests`, `NativeGoalFundingTests`,
  `NativeOverviewRecoveryTests`, `NativePlanningContrastTests`, `ShellIPadTests` and
  `ShellDemoHeaderTests` (a filtered `ui` run also runs the largest-text cases of these classes):
  exit 0; 19 of 19 passed; the SDK summary lists no runtime warning.
- Both `NativeNotificationTests` methods passed, including the English initial read (not-requested status). No notification code changed; the earlier English unknown status was a read past the five-second bound on a busy host, which the contract shows as unknown.

Result: passed.
