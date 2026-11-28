# Evidence

## Confirmed visual source

The real completed manual-rate flow captured `settings-delivery-caption-contrast/.local-output/settings-delivery-captions/green/attachments/8BB37781-BAFA-4AA0-8878-B17C2AEC45C8.png` at 1206 by 2622 pixels. Independent inspection found Manual and the date visibly pale blue on white. Separate original-image rectangles (94,1240,222,1280) and (238,1240,495,1280) contain dominant opaque glyph cores RGB (158,174,188), with 605 and 939 pixels respectively. The observed opaque canvas is white; WCAG sRGB contrast is 2.27410331896369 for each. These read-only measurements support the finding, but are not an installed regression red.

## Native TDD boundary

TDD is applicable. The existing `NativeCurrencyTests/testReportingChoiceAndManualRateSurviveRelaunchWithoutChangingOriginalBalance` will retain its real account, reporting selection, manual-rate save, relaunch, rate, and original-balance assertions. It will additionally measure both exact metadata leaves using the existing native OCR/contrast helper. Expected color red, production change, green, and source gates are not yet observed. No production source has been edited and no new heavy job has been queued.


## Actual public native red

The frozen original production candidate ran the complete existing reporting/manual-rate/relaunch journey on owned iPhone 17 / iOS 27.0 (24A434), device 6844C7D4-F74E-46F5-B8D0-67CF1A3F3FCD. The first genuine gate attempt exited75 without execution; one authorized unchanged readmission after actual holder release executed the case. Test duration 74.859 seconds. Exact Manual and actual persisted date Oct 16, 2026 were found by native OCR; both glyph measurements were 2.27410331896369 on the real white surface. All original journey and100EUR assertions completed before the sole final4.5floor failure. Native65/strict1, exact1failedcase/0skip; no setup/OCR failure or retry.

Outcome SHA256 is3ee1923ee654c2144c8477b581c28cebd25f6c2ec86c4627f5b56aa2b58da5cc. Source 3683 before/after unchanged; owned shutdown/delete 0 / lease released. Original row and both exact glyph crops were exported and visually inspected: complete, unclipped pale metadata on white. The historical artifacts were exported in sibling manual-rate-metadata-contrast/.local-output/manual-metadata-red/attachments; readings44DDA032-012E-43CC-A071-34CBD9B09844.txt, row2B5E0E5A-AA0B-492C-8BAA-6B1E6F869498.png, Manual6BD650B1-D405-43D4-8150-643C2FAE5D32.png and date57F8794E-749E-42A8-B833-D2B6B42ED163.png.

The separate green candidate starts from current Main 0d362b40 and preserves its two newly committed currency explanation cases/footer changes. The caption-only production style now uses the existing ShellSecondaryLabel asset; the same public native case has now passed as recorded below. The original temporary red checkout later became unavailable independently of this change; its observed outcome hash and measurements are retained here, without claiming that its old path is currently readable.


## Current composed source preparation

The old public native test method and metadata helper are copied exactly into the current Main currency-test file. The two newly committed reporting/daily-logging explanation cases and their helper remain byte-identical. A general three-way merge detected an overlapping insertion at the test-file header; bounded method/helper extraction then preserved the current cases without accepting conflict markers or replacing the full old file.

Only the metadata HStack production style changed. Root's reviewed exact MainActor annotation on NativeExactValuePixels.exactValue is copied as a separate compile dependency, excluded from this change's snapshot. This change did not alter the historical red candidate. Strict OpenSpec validation before production change, targeted swift-format/SwiftLint and git diff --check all returned zero. These preparation checks preceded the parent-reviewed native recovery qualification below.


## Actual public native green

The first green queue was cancelled before admission during disk exhaustion: wrapper exit 75 after an authorized SIGTERM at about 2850 seconds, with no native runner or device. This was not the default admission deadline and provides no UI result.

After the approved generated-cache cleanup, the parent authorized one recovery queue:

```sh
build-gate -- mise exec -- python3 .local-output/manual-metadata-green-recovery/run-owned.py
```

The runner is SHA256 `fb1bd756c2fa20310a898ccbed59719dfac55e103009ccaa3e9e112b1e274971`. It changes only the ignored output namespace from the reviewed `752da503` runner. Its exact native command inherits `-collect-test-diagnostics never`; this disables automatic sysdiagnose collection and is not default diagnostic qualification. Normal xcresult, original screenshots, OCR crops and text attachments remain available. No runner or source was changed during execution.

On dedicated iPhone 17 / iOS 27.0 (24A434), device `C56F4E6D-AF7B-4572-A6AA-2C36B551EB9B`, the unchanged reporting/manual-rate/relaunch case passed in 79.160 seconds. Native exit 0, strict exact-inventory exit 0: one passed test, zero failures and zero skips. Original reporting choice, persisted 1 EUR = 1.25 USD rate and original 100 EUR balance assertions all completed. The actual persisted date was Oct 16, 2026. Both Manual and date exact glyph cores measured 5.459594595411056 against the unchanged 4.5 floor, compared with 2.27410331896369 in the original red.

All 3700 frozen source paths matched before and after. Owned shutdown/delete returned 0 and the lease was released. Outcome SHA256: `8c377efc3fb2ebdd215f27d62a29ff8054412c42d0d2159922dbfd377ff883e0`.

Existing attachment export returned 0: ten attachments plus manifest. The full Settings image, original complete rate row and both exact glyph crops were inspected; metadata is intact, readable and unclipped. In `.local-output/manual-metadata-green-recovery/attachments/`:

- Original row: `47A5B1F6-EA32-42BF-9395-A5093ABBC20B.png`.
- Manual glyphs: `E184DD1F-86CB-41D8-A3DB-D7A1C741A4BA.png`.
- Date glyphs: `A037ADFC-409A-48B0-A84C-A157B1B431F5.png`.
- Full Settings: `E414CCF6-7525-4705-9607-ED28D24C6257.png`.
- Both measurements: `3C70567C-3E36-47FD-83ED-BB6BF4CA1E02.txt`.

This is bounded Light-appearance native acceptance for the changed metadata. It is not a full native, iPad, default-sysdiagnose or composed-source acceptance claim. Task 1.4 remains open for the parent composed checks and final review. Root's two existing currency explanation cases and the exact separate MainActor compile dependency remain preserved.

## Final check (2026-11-28)

Source: branch `claude/close-stalled-changes-bc2d49` at `1cb37ccc7`. Destination: dedicated
iPhone 17 `54BE9129-5CD3-4539-9E81-A63BF92CA2E2`, iOS 27.0 (24A434), Xcode 27.2 (27B52).
Logs are in `.local-output/close-stalled/`.

- `./tools/lint.sh`: exit 0.
- `build-gate -- ./tools/test-ios.sh ui` with the classes of eleven stalled changes (result `.local-output/tests-ui-20261128T090842Z-46334.xcresult`): exit 1; 26 of 33 tests passed. The regression of this change passed: `NativeCurrencyTests/testReportingChoiceAndManualRateSurviveRelaunchWithoutChangingOriginalBalance` (1 min 19 s), with both metadata contrast measurements and the financial assertions.

Gap: the two other `NativeCurrencyTests` methods failed on Settings explanation contrast (`testDailyLoggingExplanationMeetsLightContrastFloor` 1.06:1, `testReportingExplanationMeetsLightContrastFloor` 1.08:1). They measure Settings explanations, not the manual-rate metadata role of this change.
