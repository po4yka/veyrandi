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
