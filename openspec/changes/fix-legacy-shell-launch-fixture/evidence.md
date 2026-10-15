# Accepted shell launch fixture evidence

## Observed red

Frozen committed Main `1b7f3a3417fdaa246104e0b4e258f904ce960606` runs `build-gate -- mise exec -- ./tools/test-ios.sh all` with `VEYRANDI_SIMULATOR_ID=B02ABC36-F51E-4F69-B40C-E16CBC78DC94` and snapshot comparison enabled. In `.local-output/native-inventory/audit-full-native-gate/.local-output/test-ios.log`:

- `LaunchTests/testEnglishLaunchShowsFiveTabsInOrder`: failed after 21.408 seconds.
- `LaunchTests/testRussianLaunchShowsRussianShell`: failed after 19.309 seconds.
- Both fail at `ShellUITestSupport.swift:336`: “Overview navigation must exist.”

At the initial red observation, the full gate was still running and its consolidated failure screenshots and hierarchy were unavailable. The observed assertions alone did not establish the visible runtime state. The original captures are now described below.

Source evidence: `AppShell` requires an account before exposing tabs. The legacy launch cases use the raw helper without a test-store namespace or first-account save. The accepted-shell fixture will establish that required state through the real UI; it will not seed or bypass onboarding.

## Validation status

Specification validation, implementation review, real runtime green, and repository checks are recorded below only after they run. At the initial preparation stage, the active full native gate source and device remained untouched.

- Before Swift edits: `./tools/openspec.sh validate fix-legacy-shell-launch-fixture --strict --no-interactive` returned 0.

## Prepared implementation and lightweight checks

- `launchAcceptedShell` uses one UUID in `launchArguments`, selects EUR, enters “Shell fixture account” and opening “0”, waits for native save readiness, saves once, and requires the account dashboard. No account seeding or launch bypass was added.
- Both launch tests now await that helper. A source comparison confirmed the raw launch helper is byte-for-byte unchanged and the launch tests differ only in their asynchronous signatures and helper calls. All existing assertions are intact.
- `mise exec -- xcrun swift-format lint --strict UITests/ShellUITestSupport.swift UITests/LaunchTests.swift`: 0.
- `mise exec -- swiftlint lint --strict --quiet UITests/ShellUITestSupport.swift UITests/LaunchTests.swift`: 0.
- `git diff --check`: 0.

At that preparation stage, actual UI green and the relevant repository gate were pending. No new Simulator test had run concurrently with the frozen full native gate.

## Focused native attempt: startup red retained

The reviewed implementation ran once through `build-gate -- mise exec -- bash .local-output/accepted-shell/run-gated.sh`, using a newly created dedicated iPhone 17 Simulator `CE50DF22-FE01-4B6F-BB31-F6781AF90D1F`, iOS 27.0 build 24A434. The script used `xcodebuild -jobs 4`, the pinned resolved packages, `-only-testing:VeyrandiUITests/LaunchTests`, and comparison mode. No assertion was removed or skipped. This was bounded validation, not full native acceptance.

- xcodebuild exit: 65. Result bundle: `.local-output/accepted-shell/launch-tests.xcresult`.
- Summary: 2 tests, 1 passed, 1 failed, 0 skipped.
- English: failed after 19.176 seconds at the initial `native.setup.currency` wait in the new helper.
- Russian: passed after 43.667 seconds, including actual EUR/zero account save and every unchanged shell assertion.
- The retained English failure hierarchy contains only a startup activity indicator at `(191, 441, 20, 20)` in a `402 × 874` window. A frame at 17 seconds from the original failure recording confirms the startup spinner. This does not prove a retained-store error or a failure of account creation.
- The newly owned Simulator was shut down successfully and its advisory lease was released. The device and its stores remain intact. Original fullgate device `B02ABC36-F51E-4F69-B40C-E16CBC78DC94` was untouched.
- Both Swift source hashes still match the reviewed pre-run snapshot. No retry or timeout change followed this red.

Original focused evidence is under `.local-output/accepted-shell/`: `summary.json`, `outcome.json`, `english-activities.json`, `english-failure-frame.png`, and `all-attachments/manifest.json`. The English app hierarchy is `all-attachments/7536F7FB-70D5-4264-AD67-9491D893822F.txt`; its original screen recording is `DDBC4D16-E877-4FAA-8C47-97FAE5B8ADC9.mp4` in that directory. Export without `--only-failures` was needed: Xcode marks the triage attachments as not associated with failure.

At that focused red, runtime acceptance remained incomplete and the original full native gate was still running. Its failures were retained. The later startup investigation and corrected composition are recorded below.

## Original launch captures after aggregate interruption

Root explicitly authorized SIGINT to the verified owned fullgate xcodebuild process after the baseline was already red. The aggregate recorded `TEST INTERRUPTED`, wrapper exit 1, and a consolidated partial result; it is not full native acceptance. The original device was verified Shutdown and its lease released. The partial result has 2644 unit passes and one existing on-device analysis eligibility skip (`NativeOnDeviceAnalysisTests/realSyntheticAccountsProduceGroundedDurableHistory()`), 29 UI passes, the four original UI assertion failures, and one canceled/uncredited debt case. E2E and snapshots were not reached.

Original launch attachments were exported by exact case without `--only-failures` under `.local-output/native-inventory/audit-full-native-gate/.local-output/full-native/original-reds/`:

- English: `launch-en/5CF8203F-9424-4158-B924-7486EB1FFD4A.txt` contains only the startup activity indicator. The original recording's frame at 17 seconds, `launch-en/failure-frame.png`, visually confirms the spinner.
- Russian: `launch-ru/55F27C37-94B9-4974-B9BD-0280E415CEF6.txt` contains `native.setup.currency` and disabled `native.setup.continue`, with no startup spinner or store-open error. The original recording's frame at 12 seconds, `launch-ru/setup-frame.png`, visually confirms the real Russian Currency setup page.

The original Russian result confirms that the legacy fixture did not establish its required accepted-account state. At that stage, the English startup delay was a distinct unresolved boundary. A separate ignored diagnostic clone subsequently measured static startup phases; that experiment alone was not fixture acceptance or a product fix. No original failure was discarded or retried away.

## Navigation preparation (historical source review)

Root assigned `UITests/ShellNavigationTests.swift` as a separate bounded extension. Strict change validation returned 0 before that edit. Its five methods now await accepted setup and inspect the existing `native.analysis.context` plus the actual available-model runtime or unavailable-reason text. English and Russian labels come from the current String Catalog. Back checks Analytics and Cash flow; tab changes check the real account list; Add close checks the real Planning list and New budget command. No production identifiers were added.

Native Back, both independent-stack checks, both rotation checks, Add selection, title, no-alert and root-toolbar-absence assertions remain. No prior navigation case ran in the interrupted aggregate, so this is source-contract adaptation rather than an observed navigation red/green cycle. At that preparation stage, targeted SwiftLint, swift-format and diff checks passed; compilation/runtime remained pending. No extra native build or test was started for this draft.

## Privacy fixture composition

After strict specification validation, Root copied its separately owned `ShellPrivacyTests.swift` adaptation into this candidate. SHA-256: `13e5a7ee20eacfb9c4522d1effe621e618ebec9ac57332c7c89bed79cc0e268f`. Its six methods only become asynchronous and await accepted setup; assertions/helpers are unchanged. This candidate now contains the planned 13 cases. At that stage, native acceptance remained pending the separately reviewed startup fix and current asset composition.

## Current composed runtime acceptance

Committed Main `054b751be818574b6c596e1b4e65ffe15fce2cb0` was composed with these four fixture files and the separately reviewed startup fix, all five current color assets, and the current appearance-test graph. All source preimages were checked before the fast-forward and copies. No diagnostic instrumentation, model-availability override, baseline recording, test skip, retry, or timeout change was included.

A newly owned iPhone 17 Simulator `8761A92C-3B05-4F1C-9883-0A5E630A50FB`, iOS 27.0 build 24A434, ran `build-gate -- mise exec -- bash .local-output/accepted-shell/composed/run-gated.sh`. Each xcodebuild used four jobs and pinned resolved packages. The first fresh-device English case passed in 28.687s (1/1, zero failures/skips). Its real EUR zero-balance account save and every original launch assertion passed.

The subsequent 15-case composition returned xcodebuild 65 with 13 passes, two notification failures, and zero skips. **All 13 cases in this fixture change passed**: Launch 2, ShellNavigation 5, ShellPrivacy 6. Navigation retained the real context/model-readiness, independent stacks, Back, rotation, Add selection, titles, alert and toolbar assertions. Privacy retained its menu, labels, toggle propagation, and symbol pixel comparisons. The two independent notification failures remain open: the DEBUG failure-injection guard did not accept the revised count, and the real positive schedule readback reported unknown after explicit authorization and opt-in. No aggregate green or notification completion is claimed from this run.

Exact artifacts under `.local-output/native-inventory/accepted-shell-fixture/.local-output/accepted-shell/composed/`: `cold-english.log`, `cold-english-summary.json`, `cold-english.xcresult`, `shell-notifications.log`, `shell-notifications-summary.json`, `shell-notifications.xcresult`, `tests.json`, `composition.json`, and `outcome.json`. All frozen source/asset/graph hashes still matched after the run. The owned Simulator shut down successfully and its advisory lease was released; its stores were retained.

This is bounded acceptance of the 13 fixture cases. Repository-wide composed checks and corrected full native acceptance remain separate integration work. The earlier interrupted aggregate, eligibility skip, and unrelated notification failures remain uncredited.
