# Settings delivery-caption evidence

Initial read-only measurements of the retained cold Settings recording frame at notification-adapter-diagnostic/.local-output/notification-adapter/cold-first-grant/at-44s.png (1206x2622) showed the reporting explanation at about 3.277:1 and daily-logging explanation at about 3.271:1. These recordings identified the affected leaves. The installed native red and green runs below establish the changed boundary.

Actual installed-app red: `build-gate -- mise exec -- python3 .local-output/settings-delivery-captions/run-red.py`, fresh dedicated iPhone 17, iOS 27.0 (24A434). Both exact native captions measured 3.2871497452479006:1 and failed the unchanged 4.5:1 assertion. Both reached the complete visible captions; these are contrast failures, not notification setup failures. Total 2 tests, 0 passed, 2 failed, 0 skipped, 0 expected failures; xcodebuild 65; owned Simulator shutdown 0. Result: `.local-output/settings-delivery-captions/red.xcresult`.

Installed native green: `build-gate -- mise exec -- python3 .local-output/settings-delivery-captions/green/run-owned.py`, fresh dedicated iPhone 17, iOS 27.0 (24A434), completed with native and exact-inventory verifier exits 0. All three `NativeCurrencyTests` passed in 147.044 seconds, with zero failures, skips or expected failures. Both complete original explanation leaves measured 5.1051809713815475:1 against the unchanged 4.5:1 floor. The original manual-rate/reporting-currency/relaunch test also passed. All 3,646 frozen inputs remained unchanged; owned Simulator shutdown returned 0 and its lease was released. Result: `.local-output/settings-delivery-captions/green/tests.xcresult`.

The parent inspected both full native Settings captures and the retained manual-rate/relaunch capture. The changed explanations are complete and readable. This review also identified a separate low-contrast Manual/date caption inside the active manual-rate button; this change does not claim that caption passed. Applicable composed source checks and Main integration remain open under task 1.4.


## Composed source check

After the native run, the isolated candidate fast-forwarded to Main 7bfc7738. The two production leaves and all three NativeCurrencyTests bodies retained their qualified bytes. The complete source check first exited 1 because the existing optional-field mockup test exhausted one three-second VM deadline for its combined 38-form sweep. The original failure is retained in `.local-output/settings-delivery-captions/source-check-current-main/`. It did not reach package tests.

The fixture correction now checks each complete form under the unchanged three-second deadline on the same page. All descriptors, setup order, assertions and the outer 90-second limit remain unchanged. The focused five tests passed in 4.275 seconds; independent review found no issue. This separate correction is committed as 2da3c607.

`build-gate -- mise exec -- python3 .local-output/settings-delivery-captions/source-check-form-boundary/run-check-owned.py` then completed the normal `./tools/check.sh` with exit 0 in 872.772 seconds. All 2,826 Python checks passed in 177 worker batches, zero failed workers or import errors. All eight portable bundles passed 2,671 tests in 541 suites with zero actual skips or compiler warnings. Production line coverage is 93.86% (37,242/39,677), above the unchanged 93.08% floor. Specification, workflow, project, skill, color, privacy, formatting and secret checks passed. The history scan emitted a nonfatal shared-clone commit-graph warning and still scanned 1,602 commits with no leaks.

All 3,694 frozen source/reference paths matched before and after the command. Outcome SHA256: `99ffe53efea2a0ae9f2223f48dbee2ce0823ce7aef856dfcbc6fc70161c6d0c7`. This closes the two-caption source check. It does not claim acceptance of the separately queued manual-rate metadata, notification bridge, appearance-window changes or later full native composition.
