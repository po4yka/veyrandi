# Evidence

Original iPad captures show English Select in Russian Transactions: `ipad-current-v3/.local-output/adaptive-current-v3/original-captures/ipad-russian/B8DA6621-EBA7-4E5C-9E1C-91CCE56162F0.png` and `E13FB606-653B-49D7-B34A-EBF8EE7960C6.png` in the protected audit worktree. Reviewer and parent inspected the portrait image. At discovery, the exact Select key was absent from both the frozen and Main UI catalogs; the existing view already requested it through Text.shell. The synthetic English account name is user data and is not part of this defect.

The public test was added without the Select catalog entry. One genuine gated run observed the expected named Russian expectation failure at ShellCatalogTests.swift:59: Localizer with the Russian locale did not resolve Select to Выбрать. Exit was 1 with exactly one test and one issue; this was not a compiler or setup failure. The runner then atomically added only the manual Select entry, preserving Data, Done and every other entry. The identical command returned 0 with one test, zero issues and no compiler warnings: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter ShellCatalogTests.transactionSelectionActionsResolveInBothLanguages`.

The run admitted at 2026-10-16 11:33:24 UTC in slot 2. The red build and test took 173.023 seconds; the green took 29.298 seconds. All 3,779 inputs matched after red. After publication, all inputs matched with only the authorized catalog hash changed. Final catalog SHA-256 is `14637a18f64c3b01cdd80269753c312335df120670e149b579b7fd5239fa7b7a`; final source manifest SHA-256 is `9580533f9f67bdd358b6a6db7eddd9d00d50fc51f5b646bc2a8a8fe7d8220151`. The qualified owned-command helper completed child-process cleanup. No native selection result, full iPad acceptance or runtime-warning repair is claimed.

The original red/green logs, source manifests and outcome remain under `.local-output/transaction-selection-localization/.local-output/selection-localization/` in the protected audit worktree. Native English and largest-Russian label/rotation checks and composed source checks remain pending.


## Current composed package and phone qualification

The normal `./tools/check.sh` passed on Main `4ff21edae019052fbc853727b449821494581116` plus the composed candidate. It ran 2,754 Swift test methods across eight bundles and 2,966 Python tests. The public selection-label regression passed in 0.096 seconds with warnings as errors. Coverage was 94.05%, above the unchanged 94.02% floor. The signed iOS 27.0 build returned 0. Source manifest SHA256: `99808a76dd322b337b65e005013d2760133c0ab8d70bdd40a99a0094395e4551`.

Both actual Russian phone methods passed on a fresh owned iPhone 17 / iOS 27.0 (24A434): default text 96.629 seconds and largest text 94.234 seconds. SDK and strict verification returned 0: two passed, zero skips, zero expected failures and zero runtime warnings. They exercised Select → Done → Select in portrait and landscape at both sizes, plus translated analysis command labels. The independent reviewer inspected all twelve selection state captures and the analysis captures. The complete root run remained red because unrelated iPad fixture assumptions failed; its outcome SHA256 is `af0de4a065a14e1bcb8e21804485c7eaa2548202de17e7c017de73fcd784bdbd`. All 4,139 source guards and owned phone shutdown, deletion and lease release passed.

Retained phone result: `.local-output/native-current-fixture-preparation-v2/.local-output/native-current-qualification/ru-analysis.xcresult`; review: `.local-output/ru-phone-analysis-review-v2-99808/review.md` (SHA256 `291f95695e3c1d01160348927e49b7d96a7fbba2a16e38c217633512209d9abe`) in the isolated audit checkout. This commit contains the catalog and public package regression. Native fixture integration, English/largest-Russian iPad rotation, semantic analysis and the final complete Simulator gate remain open. No populated-record deletion or on-device model-generation acceptance follows from these phone checks.

## Native selection fixture integration (2026-10-17)

The complete original ten-case iPad lane passed from the closed native2 producer: ten passed, zero failed, skipped or expected failures; native and exact-inventory verification returned 0. Its 4,610-input manifest is `5df7ee2a42bf98d213dfe8afbe08c855620fb66d87cf1e940fb28dcc24a286c3`; outcome SHA-256 is `1fccc50c9b2f636e6df270a78c2b285a7b3a8d704d8213b5f9a34003303ba898`. The SDK retained ten state-update warnings. Source, signed products, signatures and test configuration stayed verified; the owned iPad was deleted and its lease released without errors.

The unchanged English and largest-Russian root/rotation methods exercised Select, Done and restored Select in both poses. The independent reviewer inspected all twelve full-device images, twelve title crops and twelve geometry receipts. Every title is complete, the actual control fits the recorded viewport and window, and Transactions stays selected. All selection traversals used zero of eight allowed scroll movements. The parent inspected the actual English normal Select and Russian largest Done landscape originals. The recorded viewports identify each pose; file names do not substitute for geometry.

This commit integrates the shared native selection helper, its generated project registration and the two previously qualified Russian phone command/selection methods. Both Swift files are byte-identical to the current signed producer. The relevant catalog translations also match. This lane does not execute the two phone methods: their earlier V3 passes remain historical, and their original managed output was later removed by another session. No fresh phone, populated-record trash or runtime-warning acceptance is claimed.

Current original iPad evidence is under Main's `.local-output/current-composed-source-recheck-20261017/ipad10-reuse-preparation/full10-review/06-roots-en/` and `07-roots-ru/`. The public selection catalog regression is included in the complete passing `8580393d` source gate. Strict fixture formatting, lint, specification and whitespace checks pass for this integration. Task 1.3 is complete for the named English/largest-Russian iPad flows. Task 2.1 remains open for pending semantic and final composed checks.

## Semantic import correction (2026-10-17)

The full semantic run on the sealed 4,610-input REV3 composition returned 1 after 3,725.201 seconds. It selected all 1,449 first-party Swift files in four groups. Its sole analyzer violation was `unused_import` at `UITests/ShellSelectionTestSupport.swift:1`: `UIKit` was unused. The other three iOS groups reported zero violations. The unsigned app build was deferred because analysis failed. Source guards matched before analysis, after analysis and at completion. The original outcome remains at `.local-output/native-demo-search-context-revision3-20261017/source/.local-output/source-compiler-run-1/outcome.json`, SHA-256 `7b5ee3df953eac8f5b7c682b8f11f94edd549f0ea3a88d6acea6367cc15e198d`.

Remove only the unused import and retain `XCTest`; the helper's assertions, gestures and captures stay unchanged. This changes no product behavior, so a new behavioral red/green test is not applicable. The actual semantic failure is the regression evidence. Fresh full semantic analysis and the dependent unsigned build remain required; this correction does not close task 2.1.

## Committed adaptive source check

The full `./tools/check.sh` returned 0 on exact Main `7e38b1eb8f9381b1668d43a3b8a3a6d0fbeacd02` in 848.386 seconds: 2,974 Python tests and 2,758 Swift tests passed; coverage is 94.06% above the unchanged 94.02% floor. All 5,106 inputs and HEAD stayed equal. Outcome SHA-256: `b6dc0b9ac60963d1f6b223d1e37fc5b92c526eab3c0206169a789ed84639e5d3`, under `.local-output/current-committed-adaptive-source-check-20261017/preparation/run-1/`. This qualifies the committed adaptive fixtures. It does not cover the later unused-import correction or pending example/Search helper. Final composed and native acceptance remain open; the separate frozen full-semantic result follows.


## Full semantic and unsigned requalification

The frozen original `640cf59d` base (the import patch is now unchanged as Main `5ae9d8bc`) plus the three reviewed example/Search helper and contract overlays completed with exit 0. The source manifest is `d9507262fb37da1ba8433c635ebdae0be0e1448d1469aec65afade021fa83b58`. Public `./tools/analyze.sh` selected all 1,449 first-party Swift files and passed in 6,573.884 seconds, within its unchanged 7,200-second bound. Fresh compiler evidence covers 1,438 iOS files and eleven host files. All eight semantic groups reported zero violations: iOS 360/360/359/359 and host 3/3/3/2. The dependent public `./tools/build.sh` passed in 200.555 seconds within its unchanged 1,200-second bound. All 5,106 source inputs and HEAD matched before analysis, after analysis, after the unsigned build and at completion.

The actual outcome is `.local-output/source-640cf59d-semantic-preparation-20261017/source/.local-output/full-semantic-composed-run-1/outcome.json`, SHA-256 `9e5fa31cdb9869acb8b1b6677d2cf4a1b45af0586bc0a14d56cb6dcea43ed102`. No analyzer warning was reported. The fresh test build and final unsigned build retain twelve and one SDK AppIntents metadata-extraction notices respectively; the host log retains its verbose manifest invocation prefix. This is compiler and semantic acceptance of the exact recorded composition. It does not qualify later LFS/runtime/mockup changes, the shared working checkout, native runtime warnings or the pending example/Search journey. Task 2.1 remains open for final composed acceptance.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- swift test --jobs 4 --filter 'NativeSpokenMoneyTests|ShellFrameContainmentTests|ShellCatalogTests|NativeNotification|ShellMenuGeometryTests|NativeInvestmentPriceOriginLabelTests'`: exit 0; 104 tests in 17 suites passed. `ShellCatalogTests` passed, including `transactionSelectionActionsResolveInBothLanguages`.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. All three `ShellIPadTests` methods passed on the phone, including the English rotation flow `testEveryNativeDestinationAndItsChromeSurviveRotation` (2 min 13 s) and the largest-Russian flow `testNativeChromeAndSheetsAtLargestRussianTextSize` (2 min 15 s); both call `assertNativeSelectionActions`.

Gap: the dedicated iPad lane was not run.
