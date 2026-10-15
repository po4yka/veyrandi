## Observed red
The actual xctestrun-adapter qualification used normal comparison, with no recording. All 34 snapshot methods executed: 17 passed and 17 failed, with no skips. This is not a green snapshot gate.

The `testCardEstimate.1.png` pair has identical 1101 × 703 dimensions. In the Estimate word region (x537–713, y269–311), the reference glyph's modal RGBA is (0, 0, 0, 255); the actual glyph is (102, 102, 108, 255), matching the new secondary caption. No alpha or layout drift was found. The Incomplete hero remains black; its changed pixels are confined to its secondary caption.

Actual images and normal-comparison logs are retained under `../ci-native-sharding/.local-output/xctestrun-adapter-qualification/`; the original baseline is under `../on-device-qualification-registration/SnapshotTests/Baselines/xcode27-ios27/`. The exact read-only pair analysis is `snapshot/readonly-pair-review.json` within the adapter qualification directory. These paths are relative to this isolated candidate root.

## Acceptance limits
This is the public visual regression boundary. The one-line source correction is implemented. The corrected native visual result and its limits are recorded below. Existing snapshots are meaningful regressions; no duplicate source-mirroring test or baseline update is included in this change.

## Source checks
Before the production edit, `./tools/openspec.sh validate fix-native-difference-status-emphasis --strict` exited 0. After the one-line correction, strict change validation, `mise exec -- swiftlint lint --strict --quiet --no-cache Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift`, `xcrun swift-format lint --strict Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift`, `python3 tools/verify-project.py`, and `git diff --check` each exited 0. Source checks do not close the installed visual comparison task.

## Corrected installed rendering and normal comparison
The parent recorded explicit candidates independently on `xcode27-ios27` and `xcode27-ios26.5`, retaining original PNGs and source guards. Recording itself was not accepted as a regression pass. Parent reviewed all62 full candidate images; independent review examined all34 changed images and all62 pixel pairs. On each runtime the Estimate status region is byte-identical to the original primary status: zero changed pixels and all1221 black glyph pixels preserved. The Incomplete hero is unchanged. All other changes are confined to the separately authored secondary-caption or scope-tint bounds, with equal dimensions and alpha. No new clipping or layout drift was found. The earlier hosted-reference AX5 crop remains a reference-component limitation, not installed-root acceptance.

The exact production Difference source bytes in the comparison clone match this one-line fix. Public `./tools/test-ios.sh snapshot` then ran in normal comparison mode on two fresh owned exact-runtime devices. Both profiles passed34/34 methods, with0failures/skips/expected failures; strict exact-inventory verification exited0 for each. The normal runner exited0, guarded all3689 source/PNG paths unchanged before and after, and shut down/deleted both owned devices and released both leases.

Actual terminal outcome: `../snapshot-color-baseline-recovery/.local-output/reviewed-color-snapshots/comparison-outcome.json`, SHA256 `dcce43d90fcf6250923f27203500ff001d6f7c8b898ec5ea6c0b3c7451a69d4d`. Per-profile summary paths there are `.local-output/tests-snapshot-20261015T214112Z-44341-summary.json` and `.local-output/tests-snapshot-20261015T214304Z-48754-summary.json`. Independent pair facts are `../ci-native-sharding/.local-output/recording-independent-pair-review.json`.

This qualifies this bounded emphasis fix and reviewed comparison candidates on both profiles. It does not qualify live System appearance delivery or the full native suite. The required composed source gate is now observed separately below.

## Composed repository source gate
The parent ran the complete `./tools/check.sh` through the genuine machine build gate on the comparison clone. `source-check-2/check-outcome.json` exited 0 from 2026-10-15 22:43:43 to 22:56:39 UTC (775.53 seconds), with all 3689 source/PNG paths unchanged before and after. The exact Difference source bytes match this fix. The retained outcome SHA256 is `55d3c5f88f7e686b3a811716a8bc23f2e750ef1fa4c7336e8b7ec3d745ddb5cc` under `../snapshot-color-baseline-recovery/.local-output/reviewed-color-snapshots/`.

The complete Python run passed 2826 tests in 177 workers, with 0 failed workers and 0 import errors. All eight portable bundles passed 2671 tests in 541 suites, including Typography (7 tests in 1 suite); no actual skips or compiler warnings were observed. Production line coverage was 93.86% (37242/39677), above the 93.08% floor. Project, specification, skills, token, security, and lint checks also passed. The earlier source-gate attempt stopped on a missing clone-local pinned browser prerequisite; its failed log is retained separately, and an explicit verified installation preceded this terminal successful run.

This closes the bounded emphasis fix's required source gate. It does not claim a new full semantic analysis, current exhaustive SDK inventory, the full native suite, or live System appearance delivery.
