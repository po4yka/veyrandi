# Evidence

## Observed before changes

- project.yml had no ASSETCATALOG_COMPILER_APPICON_NAME. App contained no native icon resource.
- Native 02 Default export had a horizontal highlight across the neck. Its cloak part included 6,256 visible skin pixels below an artificial y cut.
- Native 23A had a patch on the ribbon beneath the upper blade. The scissors part included shaded ribbon pixels and ribbon edge fragments.

## Source and integration

- 02: move exposed neck pixels to the face part through the source clothing boundary. Exact visible RGBA reassembly passes.
- 23A: use source boundary propagation without the brightness override that classified shaded ribbon as metal, and constrain the blade intersection to its visible boundary. Exact visible RGBA reassembly passes.
- All 61 native source bitmap files match their exact prepared parts. All original foregrounds remain unchanged. No private Icon Composer configuration was edited.
- All 27 native Default renders and semantic parts were inspected for the same class of defect. Affected 02 and 23A appearances were re-exported for effects 26 and 27. The retained native before images are in the gallery.
- The public visual boundary supplied the observed red/green evidence. No new Swift behavior or numerical logic is introduced; a unit test of asset field names would mirror implementation rather than prove native rendering.
- python3 tools/verify-project.py --write and python3 tools/verify-project.py: passed. Generator output preserves the pre-existing source/test inventory and adds one icon resource plus the primary-icon setting in both configurations.
- The unsigned build-for-testing completed in .local-output/static-analysis.EG0o74. Compiler evidence covers all 1,463 first-party Swift files. App bundle Info.plist names VeyrandiNorn04 under CFBundlePrimaryIcon for both iPhone and iPad; no alternate icon entry is present.
- The generated app installed and launched on the dedicated iPhone 17 with iOS 27.0 and with iOS 26.5. It also installed on the dedicated iPad mini with iPadOS 27.0. This is local Simulator evidence, not signing or store acceptance.

## Simulator observations

- iPhone 17, iOS 27.0 (24A434), B68CB693-8097-4FA8-83B9-0B6E657E3C40: all six Home Screen appearances inspected.
- iPad mini, iPadOS 27.0 (24A434), E511503C-19B7-4BC4-A057-1348E0E4EA9E: all six Home Screen appearances inspected.
- iPhone 17 Pro, iOS 26.5 (23F77), 0A5A5DF8-4FE4-4038-B479-0ADA7223F8BD: all six Home Screen appearances inspected on a fresh dedicated device. The previous 26.5 device lost its accessibility tree; restart restored control, but its system and app icons were empty in Clear/Tinted. The fresh device renders both Apple icons and Norn 04 correctly without artwork changes.
- Tinted checks use system wallpaper suggestions at Luma 100%: neutral gray on iOS 27 and azure on iOS 26.5. Arbitrary hue and brightness combinations were not verified.
- Eighteen original full screenshots and their unresampled icon crops are published in artwork/ios-app-icons/semantic/simulator-review. The manifest records device, runtime, screenshot hashes, crop coordinates, and limits. These captures prove the installed icon on these Simulators; they do not prove signing or store acceptance.

## Final validation

- .local-output/icon-art/ios-refinement/.analysis-venv/bin/python .local-output/icon-art/ios-integration/verify-final.py: passed. Twenty-seven exact source assemblies, 61 native source parts, 324 decoded native exports, 28 archives, the byte-identical primary 04 copy, and 18 actual Simulator captures pass.
- Gallery inspected at widths 390 and 1440: no horizontal overflow or failed images. All 12 effects-generation/appearance combinations display 27 comparison cards. Browser error console is empty.
- python3 tools/verify-artwork-lfs.py: passed (1,960 staged hydrated assets; 32 galleries).
- python3 tools/verify-project.py: passed.
- ./tools/openspec.sh validate integrate-primary-norn-icon --strict --no-interactive: passed.
- git diff --check: passed.
- The first shared-checkout build completed, then semantic analysis found unused_import in an unrelated uncommitted Overview file. That run was stopped (exit 143); it is not a full analysis pass.
- Final acceptance runs in a managed clean checkout of main at 55ea223b with only the intended staged icon changes. No unrelated working-tree Swift edits are present there. The generated project also includes four references to the already committed MotionTokenTests.swift; the owner explicitly approved those generated references on 2026-10-17. No Motion source edit is included.
- build-gate -- ./tools/check.sh: failed at the Python suite after all 3,020 cases ran. One existing HTML mockup case fails: test_root_mockup_ai_settings_preview.AiSettingsPreviewTests.test_preview_shows_both_chips_and_apply_draws_the_check_once expects draw=false on a repeated render, but observes draw=true. Both the test and root-screens.html are byte-identical to main at 55ea223b in this isolated checkout. The targeted unittest reproduces the failure. No mockup source or assertion is changed for this icon task.
- Earlier stages in that check passed: LFS assets, strict specifications, workflow lint, security scan, and pinned browser verification. The unchanged remaining stages were copied from tools/check.sh to an ignored local script and run through build-gate. They passed (exit 0): project and skill verification, color-token gates, privacy plist, lint/format, 2,760 Swift tests in eight bundles, and combined production coverage 94.05% (39,142/41,620 lines), above the 94.02% floor. This does not suppress the failed overall check.sh result.
- build-gate -- ./tools/analyze.sh: fresh unsigned build-for-testing and host build passed. Compiler evidence covers all 1,451 first-party Swift files. Fresh app metadata names VeyrandiNorn04 as primary for both iPhone and iPad. Full semantic analysis passed (exit 0): 1,440 iOS files and 11 host files, zero violations. Logs are in the isolated checkout under .local-output/icon-validation/ and .local-output/static-analysis.Ym6nwI/.

All six tasks have observed evidence. Overall check.sh is not green because of the reproduced, unchanged HTML mockup failure described above; the icon checks, fresh builds, full Swift analysis, and all remaining check.sh stages pass. The owner requested a commit on main and a remote push on 2026-10-17, limited to this icon result and the explicitly approved generated references.
