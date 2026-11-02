# Evidence

## Specification and setup

- `./tools/openspec.sh validate add-native-thinking-orbs --strict --no-interactive`: passed before production edits.
- Initial OpenSpec execution failed because local node_modules lacked braces. `npm ci --ignore-scripts --no-audit --no-fund` repaired the pinned installation; no dependency versions changed.
- `python3 tools/verify-project.py --write`: regenerated the motion test graph from the manifests.

## Slice 1: playback

- RED: `swift test --filter OrbPlaybackTests`, expected behavior failure in `pauseResume`: elapsed time was 80 instead of 2 while paused, then 81 instead of 3 after resume. Compilation succeeded. Log: `.local-output/thinking-orbs/playback-red.log`.
- GREEN: `swift test --filter 'OrbPlaybackTests|OrbWorkingTests'`: 5 tests passed, including five eligibility cases. Log: `.local-output/thinking-orbs/playback-green.log`.

## Slice 2: patterns

- RED: `swift test --filter OrbGeometryTests`: distinct-pattern test failed for the eight patterns that still used Working geometry, at both sizes (16 issues). Frame bounds and motion tests passed. Log: `.local-output/thinking-orbs/geometry-red.log`.
- GREEN: `swift test --filter 'OrbGeometryTests|OrbPlaybackTests|OrbWorkingTests'`: 8 tests passed, including both size profiles and all nine state cases. Log: `.local-output/thinking-orbs/geometry-green.log`.

## Slice 3: native status

- RED: `VEYRANDI_SIMULATOR_ID=1B79FC9E-DA19-4874-A110-329EDFFAB942 ./tools/test-ios.sh ui`: Home passed; `ThinkingOrbTests.testCancelReplacesStatus` failed because status and Cancel were absent. The unsigned iOS build succeeded. Result details in `.local-output/thinking-orbs/status-red.log` and the corresponding xcresult.
- GREEN: the same `test-ios.sh ui` command passed Home and cancellation tests on the dedicated iOS 27 Simulator. Log: `.local-output/thinking-orbs/status-green.log`.
- `swift test --filter 'OrbPlaybackTests|OrbGeometryTests|OrbWorkingTests|OrbRenderingTests'`: 11 tests passed, including nine render cases, adaptive sizing, and RU resources. Log: `.local-output/thinking-orbs/native-host.log`.
- SwiftUI's Reduce Motion environment value is read-only in the installed SDK. Image comparisons use the supported `isActive: false` input for a deterministic initial frame; actual Reduce Motion remains a native setting/lifecycle check.

## Final drawing-order correction

- RED: `swift test --filter OrbGeometryTests` failed with 14 expected line-order issues for Connecting across times and sizes. GREEN: the same three tests passed after lines were sorted by midpoint depth. Logs: `.local-output/thinking-orbs/line-order-red.log` and `line-order-green.log`. No drawing formula or view contract changed. The two orb sheets changed only at Connecting line intersections (iOS 27 difference bounds: x 932–994, y 949–1029). The refreshed candidates were recorded and visually inspected for both profiles; the four status references are unchanged.

## Slice 4: native and integrated checks

- `./tools/check.sh`: passed. Final log: `.local-output/thinking-orbs/check-clean.log`. Production coverage is 96.4557% (displayed as 96.46%); the existing 96.45% floor is unchanged. A trial floor of 96.46% rejected the unrounded result and was removed.
- The snapshot recording inventory now includes six orb cases and all three existing OCR/readability checks. RED: `python3 -m unittest discover -s tools/tests -p test_recording_result.py` rejected the correct three-passing-test inventory. GREEN: the same four tests passed after the verifier was corrected. Logs: `recording-inventory-red.log` and `recording-inventory-green.log` under `.local-output/thinking-orbs/`.
- Scoped recording produced exactly six expected recording failures for each registered profile, `xcode27-ios27` and `xcode27-ios26.5`. All twelve candidates were inspected. Both sizes and all patterns fit; EN/RU status wraps at accessibility3 and Cancel is below it. Existing image references were not changed.
- `VEYRANDI_SIMULATOR_ID=1B79FC9E-DA19-4874-A110-329EDFFAB942 ./tools/test-ios.sh all`: passed, 2,064 tests, zero failures or skips. Result: `.local-output/tests-all-20261008T113121Z-16079.xcresult`. This includes normal Home launch, native cancel/complete/fail replacement, playback/state controls, scrolling, the accessibility audit, and image comparison mode.
- `VEYRANDI_SIMULATOR_ID=AEA742E3-B370-4E46-819D-94C8108950E1 ./tools/test-ios.sh snapshot`: passed comparison on iOS 26.5. Result: `.local-output/tests-snapshot-20261008T113830Z-26847.xcresult`.
- Unsigned Release build passed with `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -disableAutomaticPackageResolution -onlyUsePackageVersionsFromResolvedFile -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath .local-output/ReleaseOrbs CODE_SIGNING_ALLOWED=NO build`. `strings` and `nm` confirmed that the executable has no gallery symbol or launch override. Installed Release launched with the override on the dedicated iPad and showed `home.title` and `home.description`, with no gallery controls.
- Native output inspected on the dedicated iPhone 17 and iPad Pro 11-inch (M5, iOS 27). The gallery has no clipped marks, overlapping controls, or particle accessibility nodes. Both sizes remain legible as decorative activity cues. Active and paused output was captured in `.local-output/thinking-orbs/iphone-motion.mp4` and `ipad-motion.mp4`. The iPhone recording also includes test-runner transitions; these are not orb behavior.
- iPad video frames at 44 and 47 seconds show the same paused phase. In the particle region, mean RGB difference was 0.000063/255 (video compression), versus 5.7194/255 between active and paused frames. This verifies visible freezing, not absence of renderer callbacks.

## Remaining native acceptance limits

- The five lifecycle gates, pause retention, rapid state changes, and resume without catch-up passed model tests. The view uses a paused TimelineView and keeps the timeline closure inside the orb. Runtime counts for paused/offscreen rendering and parent body invalidation are not verified: the debugger refused attachment with `Not allowed to attach to process`. Next check: attach Instruments/SwiftUI profiling to the DEBUG gallery on a host with debugger access, then compare active, paused, scrolled-out, and backgrounded intervals.
- Accessibility hierarchy and native audit passed for descriptions, traits, clipping, and hit regions. VoiceOver speech/focus traversal and hardware-keyboard activation have not been observed. Next check: run the DEBUG gallery with VoiceOver and keyboard navigation, traverse status then Cancel, and check that frames never announce or move focus.
- A live Reduce Motion toggle was attempted in the dedicated Simulator Settings. The automation tool failed with `HID broker socket path is too long`; tapping the row label did not change the switch. No setting was changed. Next check: toggle Settings > Accessibility > Motion > Reduce Motion while the gallery is active, then disable it and verify saved-phase resume.
- Physical-device energy and frame-rate performance remain unverified. No device, signing, publication, commit, or push was performed.

## Final validation follow-up

- The first full semantic scan inspected 641 files and found four import issues in the new geometry files and geometry tests. The test import was removed. The geometry imports were narrowed to Darwin and C math calls were qualified. Removing all math imports was tested and rejected by the compiler because sin/cos were unavailable; this failure did not ship. Targeted semantic checks passed for all four corrected files, with no suppression.
- The first all-layer repeat detected the expected two changed orb sheets. That failing run was stopped before retrying with reviewed references; it is not counted as passing evidence. Existing Home, card, and status image cases passed in that run.
- Final `./tools/check.sh` passed after the corrections (`check-clean.log`). The final all-layer Simulator run passed all 2,064 tests with no skips or failures (`.local-output/tests-all-20261008T120056Z-72036.xcresult`). The final unsigned Release build passed (`release-clean.log`), and binary inspection again found no gallery symbol or launch override. Final iOS 26.5 snapshot comparison also passed (`.local-output/tests-snapshot-20261008T120605Z-79282.xcresult`). Final `VEYRANDI_ANALYSIS_JOBS=8 ./tools/analyze.sh` passed: compiler and semantic coverage include all 641 first-party files, with zero violations. Log: `.local-output/thinking-orbs/analyze-clean.log`; complete build and group logs: `.local-output/static-analysis.Lc5JFl/`. Its unsigned build-for-testing also covers the app build gate; no separate duplicate Debug build is required.

- A ten-phase contact sheet from native iPad video was inspected at `.local-output/thinking-orbs/ipad-motion-phases.png`; all nine patterns remain in bounds at both sizes across the sampled motion.

- Final strict OpenSpec validation and `git diff --check` passed. Existing snapshot references and the coverage floor remain unchanged. The Git index is empty. Native acceptance task 4.2 remains open only for the limits and next checks listed above.

## Review fixes

Logs for this section are under `.local-output/orb-review/`.

- New pattern phase: RED: `swift test --filter OrbPlaybackTests` failed in `unsynchronizedState`. A pattern that playback had not synchronized returned 12 seconds instead of 0 (2 issues). GREEN: `OrbPlayback.elapsed(for:at:)` returns 0 for an unsynchronized state; the 12 motion tests passed (`phase-red.log`, `phase-green.log`). The first frame of a new pattern no longer uses the earlier pattern's time.
- Depth order: RED: `swift test --filter OrbGeometryTests` failed `markOrder` with 8 issues. All lines were drawn before all dots. GREEN: `OrbFrame.marks` merges dots and lines by depth, and the Canvas draws that sequence; the 13 motion tests passed (`depth-red.log`, `depth-green.log`). Recordings for `xcode27-ios27` and `xcode27-ios26.5` changed only the Connecting row of the two orb sheets (bounds x 790–1030, y 947–1079). The candidates were inspected: near lines now cover far nodes, and all marks stay in bounds.
- Contrast: RED: `swift test --filter OrbContrastTests` failed with 50 issues while `OrbContrast.opacity` returned the frame value. GREEN: the floor and the Increase Contrast mapping passed with the 15 motion tests (`contrast-red.log`, `contrast-green.log`). The Canvas reads `colorSchemeContrast`. New snapshot case `testOrbsIncreasedContrast` uses the high-contrast trait. Recordings for both profiles changed the Searching to Connecting rows of the orb sheets and the status orb only; candidates were inspected. Faint Searching dots are stronger, and the increased-contrast sheet is darker with visible depth.
- Draw batches: RED: `swift test --filter OrbBatchTests` failed with 72 issues while each mark had its own batch. GREEN: consecutive marks with one kind and a 1/32 opacity step share a path; the 17 motion tests passed (`batch-red.log`, `batch-green.log`). Dense regular frames went from 96 to 192 fills to 5 to 21 (Searching 80 to 92). Recordings for both profiles changed all orb images by at most 5/255 in status rows. The sheets changed by quantization and, at overlap clusters (sphere poles, Composing tips), by up to 91/255 because overlapping dots in one path no longer add opacity. Candidates were inspected; shapes and depth cues are unchanged. Frame rate and energy on a device remain unmeasured.
- Status arrangement: RED: `swift test --filter OrbStatusLayoutTests` did not compile because `OrbStatusLayout` was absent; no behavior assertion ran. GREEN: one `OrbStatusLayout` replaced `ViewThatFits` and the type-size branch, and the 19 motion tests passed (`layout-red.log`, `layout-green.log`). The status images grew by 4 points. A temporary iOS 27 measurement test showed the cause: under the zero-height proposal of the snapshot host, the earlier `VStack` compressed Cancel to 58 points; normal proposals gave 62 points for both layouts. The new layout always uses 62 points. The temporary test was removed. Candidates for both profiles were inspected: text and Cancel positions are unchanged except for that 2-point Cancel offset.
- Orb alignment: the 5-point offset from the first baseline to the orb center is now a `@ScaledMetric` relative to body text. TDD is not applicable to this visual alignment: no public value exposes it, and the AX3 status snapshots are its boundary. Recordings for both profiles changed only the orb area of the four status images (x 55–101, y 104–172 pixels). At AX3 the orb center moved from near the baseline to the middle of the first-line capitals. The default size keeps the 5-point offset.
- Cancel target: a temporary iOS 27 measurement showed that the label `minHeight: 44` inside the bordered bezel made Cancel 58 points tall at the default text size. A native large control is 50 points tall there and at least 44 points at all measured sizes. RED: `xcodebuild … -only-testing:VeyrandiUITests/ThinkingOrbTests/testCancelUsesANativeTouchTarget test` failed: 58.0 is greater than 52.0. GREEN: with `.controlSize(.large)`, all four `ThinkingOrbTests` UI tests passed on iOS 27 (`cancel-red.log`, `cancel-green.log`). At AX3 the native large control is 78 points; the four status candidates for both profiles were inspected and Cancel is not clipped.
- Shipped strings: RED: `swift test --filter productionCatalog` failed with 7 issues; test and gallery keys had Russian values in the production catalog. GREEN: the catalog keeps only `Cancel`, now with a translator comment; the gallery uses verbatim development text; the synthetic snapshot status moved to `SnapshotTests/Localizable.xcstrings`, so the snapshot file no longer needs `@testable`. The 20 motion tests passed (`strings-red.log`, `strings-green.log`). Recordings for both profiles produced byte-identical images, including Russian text from the test bundle. The four `ThinkingOrbTests` UI tests passed on iOS 27 (`strings-ui.log`).
- Gallery restart: RED: `xcodebuild … -only-testing:VeyrandiUITests/ThinkingOrbTests/testRestartResumesAPausedPreview test` failed: the playback button stayed "Play" after Restart preview. GREEN: Restart clears the outcome, turns playback on, and gives every gallery orb a new identity, so motion starts at the initial phase; all five `ThinkingOrbTests` passed on iOS 27 (`restart-red.log`, `restart-green.log`). Pattern names no longer depend on catalog keys after the shipped-strings fix.
- View lifecycle: `ThinkingOrbLifecycleTests` drives the real `ThinkingOrb` wiring in the DEBUG gallery through screenshots, because the orb is hidden from accessibility. The three tests passed on iOS 27 (`lifecycle-green.log`). A first byte-equality version failed after background and foreground because one pixel changed by one level; the comparison now ignores changes of 16 levels or less. TDD red is not applicable because the behavior existed. Mutation check: without `onChange(of: activity)`, `testPauseFreezesThePhaseAndPlayResumesMotion` failed because the orb never started (`lifecycle-mutation.log`); the source was restored. Screenshots cannot prove that drawing stops while the app is in the background or offscreen; profiling remains the next check.
- Unit test strength: the render test now counts covered pixels instead of the byte length; the distinct-pattern test compares occupied cells of a 16 by 16 grid, and needs at least 20% different cells (the closest pair, Searching and Solving, differs by 28% at 64 points); `motion()` no longer computes the same frames again. TDD red is not applicable to test-only changes. Mutation checks: an empty Canvas failed the render test for all 18 pattern and size cases (`tests-mutation-empty.log`); a Solving copy of Searching with another emphasis failed the grid comparison (`tests-mutation-same.log`). Sources were restored, and the 20 motion tests passed (`tests-green.log`).
- Gallery UI test: `testOutcomesPlaybackAndStateSelection` now pauses the preview and compares screenshots of the `orb.status.example` container before and after it selects Searching; more than 20 pixels must change. It waits for each outcome, status, and Cancel element before it reads them. The pixel comparison is shared in `UITests/ScreenshotDifference.swift`. TDD red is not applicable to this test-only change. `VEYRANDI_SIMULATOR_ID=1B79FC9E-DA19-4874-A110-329EDFFAB942 ./tools/test-ios.sh ui` passed 9 tests, including the accessibility audit (`.local-output/tests-ui-20261008T135653Z-65483.xcresult`).
- Release exclusion: `./tools/verify-release.sh` builds the unsigned Release Simulator app and searches its bundle for `show-thinking-orbs` and `ThinkingOrbGallery`. It passed in 1 minute 50 seconds. The same search found both markers in the Debug app, so the check detects them. CI runs the script before semantic analysis. The installed Release launch check from the earlier evidence was not repeated.

## October 8 choreography follow-up

The owner authorized all motion-audit improvements, sub-agent implementation, and incremental
commits and pushes to PR #7. Start: 4cca392. Preserve the existing PR review fixes.
The frame-output, playback, and view seams remain approved; no additional test seam needs a
public API. Contract edits are documentation only; production TDD is not applicable to this slice.

Strict validation: `./tools/openspec.sh validate add-native-thinking-orbs --strict --no-interactive`
passed before implementation. Visibility envelopes preserve stable-mark contrast while allowing
the newly required pole, packet, and edge fades.

### Visibility envelopes

- `swift test --filter OrbContrastTests`: RED had 6 expected visibility issues; GREEN passed
  3 tests. Separate visibility multiplies contrast-mapped base ink; stable mark floors are unchanged.
- `swift test --filter 'OrbRenderingTests/transientDrawing|OrbBatchTests/visibility'`: RED had
  2 expected failures (lost batch visibility and a fully faded mark still drawn). GREEN with
  `|OrbContrastTests` added passed 5 tests. The real Canvas renders no pixels at zero visibility.
- Logs: `.local-output/thinking-orbs-choreography/core/{visibility,render}-{red,green}.log`.
  A temporary read-only environment-key compile error was fixed before recording behavioral RED.

### Working choreography

- `swift test --filter OrbWorkingTests`: RED had 6 expected issues for uniform radii,
  missing ghost paths, and repeated sample-step frames. GREEN passed both tests (both size cases).
- Working now uses cached varied paths, independent signed particle speeds, role-specific radii
  and ink, and a slower assembly rotation. Inline has its own timing and density.
- Logs: `.local-output/thinking-orbs-choreography/core/working-{red,green}.log`.

### Sphere choreography

Each command ran through the approved `OrbGeometry.frame(state:size:time:)` output boundary. Compilation failures from concurrent renderer test edits were retried before behavioral evidence; they are not counted as red tests.

- Searching: `swift test --scratch-path .local-output/orb-sphere-build --filter OrbSphereChoreographyTests` failed with three issues: uniform latitude counts at both sizes and missing inline radius ridge. After pole-aware cached sampling and front-gated radius/ink ridge, the same command passed. Logs: `search-red.log`, `search-green.log`.
- Solving: `swift test --scratch-path .local-output/orb-sphere-build --filter OrbSphereChoreographyTests/solveSequence` failed with six issues: no per-turn hold, no restoration, no solved rest. After XYZ quarter-turns and inverse ZYX, the whole sphere suite passed. Logs: `solve-red.log`, `solve-green.log`.
- Listening: `swift test --scratch-path .local-output/orb-sphere-build --filter OrbSphereChoreographyTests/listeningRings` failed with four issues: radius varied around each latitude rather than by ring and relative motion was too small. Two radial waves and globe yaw passed the sphere suite. Logs: `listen-red.log`, `listen-green.log`.
- Connecting: `swift test --scratch-path .local-output/orb-sphere-build --filter OrbSphereChoreographyTests/network` failed with eight issues: fixed edge count, packets inside the sphere, and no packet/edge envelopes. Independent surface drift, proximity edges, node pulses, spherical packet paths and faded endpoint handoffs passed. Logs: `network-red.log`, `network-green.log`.
- Searching cadence: `swift test --scratch-path .local-output/orb-sphere-build --filter OrbSphereChoreographyTests/searchTempo` failed at both sizes (one front ridge arrival in 2.5 seconds). Separate fast scan rates passed without speeding up globe rotation. Logs: `search-tempo-red.log`, `search-tempo-green.log`.

## Final checks

- `swift test --scratch-path .local-output/orb-sphere-build --filter 'OrbSphereChoreographyTests|OrbGeometryTests'`: 12 tests passed in two suites. This includes eight new choreography tests with both size cases, existing all-state bounds/distinction/depth ordering, sampled bounds across 59.2 seconds per state, polar gap spacing, and weighted-ink continuity across packet endpoint switches. Log: `regression.log`.
- `swiftlint lint --strict --quiet Sources/VeyrandiUI/ThinkingOrbs/OrbGeometry+Sphere.swift Sources/VeyrandiUI/ThinkingOrbs/OrbGeometry+Solving.swift Sources/VeyrandiUI/ThinkingOrbs/OrbGeometry+Connecting.swift Tests/VeyrandiMotionTests/OrbSphereChoreographyTests.swift`: passed; `lint.log` empty.
- `swift-format lint --strict` on the same four files: passed.
- `git diff --check`: passed.

## Native tuning and review notes

- Searching: yaw 0.72/1.0 rad/s inline/regular; scan 10.4/8.6 rad/s; oscillating tilt; two size-specific radius profiles.
- Solving: inline 0.9-second slots and 1.2-second rest (6.6-second cycle); regular 0.72-second slots and 1.08-second rest (5.4-second cycle). Each slot spends 75% in an eased turn and 25% holding. Global yaw/tilt continues during geometric rest.
- Listening: radial wave speeds 7.8/4.7 rad/s inline and 9.0/5.3 regular; independent frequencies across latitude; crest emphasis; yaw 0.62/0.8 rad/s.
- Connecting: 10/20 nodes plus 2/5 packets; deterministic independent drift; smooth proximity visibility; yaw 0.30/0.38 rad/s; packet trip times 3.1/2.4 seconds and staggered endpoint changes. Packets fade out before switching pairs. Geodesic interpolation preserves unit-sphere distance.
- Network edge cap remains 64; the temporal regression requires fewer than 64 and passed, so budget truncation did not activate across sampled sequences.
- All rates are native tuning, not a copied implementation. Parent must inspect native live motion and image comparisons before visual acceptance. No physical-device or frame-rate claim.

Full logs are under `.local-output/thinking-orbs-choreography/sphere/`.

### Curve choreography

Every command uses `swift test --scratch-path .local-output/orb-curve-build`.

1. `--filter OrbCurveChoreographyTests/poleBraid`: RED, 6 expected issues across both sizes. Missing faint sphere and spherical radial crossings. `01-weaving-red.log`. GREEN, 1 test with 2 cases; `01-weaving-green.log`.
2. `--filter OrbCurveChoreographyTests/sphericalRibbon`: RED, 8 expected issues across both sizes. Missing ghost, normalized sphere surface, and soft edge lanes. `02-composing-red.log`. GREEN with `--filter OrbCurveChoreographyTests`, 2 tests; `02-composing-green.log`.
3. `--filter OrbCurveChoreographyTests/breathingBand`: RED, 451 expected issues across both sizes. Non-planar ring, missing second spatial harmonic, overlapping dots. `03-breathing-red.log`. GREEN with `--filter OrbCurveChoreographyTests`, 3 tests; `03-breathing-green.log`.
4. `--filter OrbCurveChoreographyTests/heldShapes`: RED, 6,662 expected issues across both sizes. No formed-shape hold, no aligned square, overlapping dots. `04-shaping-red.log`. GREEN with `--filter OrbCurveChoreographyTests`, 4 tests; `04-shaping-green.log`.

Added regression coverage for arc spacing in each midpoint morph and continuity of visibility-weighted geometry through 240 phases per curve and size. Final `--filter OrbCurveChoreographyTests`: 6 tests passed, 0 failures; `05-curve-regression.log`.

Scoped `swiftlint lint --strict --quiet --no-cache` and `xcrun swift-format lint --strict` passed for all five owned Swift files; `lint.log` empty. `git diff --check` passed for owned paths.

## Profiles

- Weaving: 14/40 points per strand plus 18/48 ghost points; inline/regular yaw 0.95/0.64 radians per second, pole travel 0.11/0.075 normalized cycles per second. Three spherical helices, continuous radial crossings, visibility fade at both ends.
- Composing: 3x14/5x32 lane points plus 18/48 ghost points; two wave rates 3.9 and -2.7 radians per second, with inline multiplier 1.28. Fixed camera and fixed ghost. Samples normalized to radius one; lane edges fade.
- Breathing: 2x14/3x32 points; two radial wave rates 3.7 and -2.1 radians per second, inline multiplier 1.16. No ghost, no depth, no yaw. Staggered lanes keep every pair's physical gap greater than 0.08 pt at the tested phases.
- Shaping: 14/24 points; inline/regular stage 1.1/1.0 s, 60 percent hold then 40 percent eased morph. Cached 192-sample source paths and per-frame arc-length resampling. Axis-aligned square starts at top-center. Continuous 1.4 percent pulse.

Snapshot times: Shaping regular `[0.2,0.8,1.2,1.8,2.2,2.8]`, inline `[0.22,0.88,1.32,1.98,2.42,3.08]`. Other curves `[0,0.3,0.6,0.9,1.2,1.5]`.


Full logs are under `.local-output/thinking-orbs-choreography/curves/`. Native comparison remains pending.

### Occlusion-safe Canvas batches

- `swift test --scratch-path .local-output/orb-batch-build --filter OrbBatchTests`:
  RED had 15 issues after the new geometry exceeded the existing draw-call budgets.
  GREEN passed 6 tests. The complete motion target passed 41 tests in 9 suites.
- Projected bounds include line widths and a 0.5-point antialias margin. Dependencies
  preserve every overlapping pair's depth order. Only disjoint marks with the same
  quantized style share a path. Transitive occlusion, crossed strokes, antialias edges,
  no-loss mark multisets, and actual Canvas scale have regression coverage.
- Aggregate batches fell from 784 to 452 for 1,464 marks. Dense-frame 2x and aggregate
  3x reduction requirements did not change. At 320 marks the bounded quadratic pass
  checks at most 51,040 pairs; this is not a device-performance measurement.
- Scoped strict lint, formatting, and diff checks passed. Logs:
  `.local-output/thinking-orbs-choreography/batching/{red,green,motion-green,lint}.log`.
  Native comparison remains pending because overlapping dots now composite separately.

### Integration review

- The first broad `check.sh` run passed specs, secret scanning, and 215 tooling tests,
  then found six short test variable names and one collection-format conflict. Test
  names and the line fixture were corrected. Scoped strict lint and formatting passed.
- The first sequence-snapshot build found a required explicit `self` capture in the
  test view's `ForEach` closure. It was corrected before recording candidates.
- Independent source review found no missing choreography, clipping, phase-wrap,
  fade, inverse-sequence, or occlusion defect. Native readability remains a separate check.
- Structured source review against 4cca392 completed with no P0 findings. Its exact-change
  TruffleHog scan passed. Command: the installed autoreview helper, `--mode branch
  --base 4cca392`; output: `/tmp/veyrandi-orb-choreography-review.{md,json}`.
  This review covers the committed choreography and renderer, not later native acceptance.

### Sequence snapshots and broad checks

- Snapshot inventory TDD: `python3 -m unittest tools/tests/test_recording_result.py`
  first failed with 2 expected issues for missing sequence cases; then all 6 tests
  passed. Logs: `.local-output/thinking-orbs-choreography/sequence/inventory-{red,green}.log`.
- Added four production-Canvas sequence sheets per profile: light, dark, and both
  appearances with Increase Contrast. All nine patterns and both native sizes have
  six labeled phases, including turn/reverse/rest and shape hold/morph samples.
- Explicit recording produced 29 candidates per profile on iOS 27 and 26.5; the
  three readability assertions passed. These recording runs are not regression passes.
  Result bundles: `recording-20261008T143857Z-48980.xcresult` and
  `recording-20261008T144304Z-55347.xcresult` under `.local-output/`.
- Inspected all 11 orb/status candidates in each profile, including enlarged sequence
  sheets and English/Russian accessibility-size rows. Marks remain in bounds; the
  ghost and foreground roles retain different ink; native Cancel and wrapped text
  are not clipped. Existing Home and Difference card references are byte-unchanged.
- iOS 26.5 comparison mode passed all 32 snapshot tests, with no recording:
  `.local-output/tests-snapshot-20261008T144823Z-60596.xcresult`.
- `./tools/check.sh` passed after lint fixes: strict specs, 215 tooling tests, 2,068
  package tests, and production line coverage 96.46% above the unchanged 96.45% floor.
  Log: `.local-output/thinking-orbs-choreography/check-retry.log`.
- `./tools/verify-release.sh` passed. The unsigned Release bundle contains neither
  the development gallery nor its launch argument. Log:
  `.local-output/thinking-orbs-choreography/release.log`.

### Native Reduce Motion regression

- Added `ThinkingOrbReduceMotionTests` to the source-generated test graph. The test
  uses only the real Settings application and public XCUIAutomation controls.
- First run failed because Settings exposes a wide label-plus-switch accessibility
  frame, and its center tap did not change the value. The test now targets the
  observed switch position within that element and keeps the value assertion.
  This was a fixture failure, not a product TDD red result.
- The dedicated iPad iOS 27 run passed in 48.099 seconds: moving frames, actual system
  value 0 to 1, two fixed-frame comparisons, usable Cancel and immediate replacement,
  system value 1 to 0, then moving frames. Cleanup restored the original Off setting.
- Scoped strict lint and formatting passed. Exact command, first failure, screenshots,
  final log and result bundle are under
  `.local-output/thinking-orbs-choreography/reduce-motion/`; final bundle `second-run.xcresult`.

### Fresh iPhone motion inspection

- Installed the current Debug app on the dedicated iPhone 17, iOS 27. Inspected all
  nine patterns at both sizes in fresh light and dark recordings, including the fast
  scan, held turns, drifting connections, braid crossings, ribbon waves, and shape holds.
- Native controls passed pause/play, scroll/return, state selection, restart, Cancel,
  Complete and Fail. Paused screenshots are exactly equal after conversion to RGB;
  resumed recording frames change. No clipping of fully visible marks or lost control
  was observed. Small drawings remain visible beside their stable labels.
- Reviewed fresh top/lower contact sheets and full native screenshots. Evidence and
  recordings: `.local-output/thinking-orbs-choreography/iphone-native/evidence.md`.
  Appearance was restored to light. These checks do not measure frame rate or energy.

- iOS 27 comparison passed all 32 snapshot tests with zero failures or skips. It
  reused the analyzer's successful unsigned build with `xcodebuild test-without-building`
  and recording disabled. Bundle:
  `.local-output/thinking-orbs-choreography/compare-ios27.xcresult`.
- An additional full-gate attempt on iOS 26.5 stalled before the first Canvas draw.
  A process sample shows `ImageRenderer.init` waiting in UIKit `UIScreen` setup while
  UIKit's configuration loader waits for an XPC reply. The test runner was stopped;
  that run is not passing evidence. Stack sample:
  `.local-output/thinking-orbs-choreography/orb-render-sample.txt`.
  The full gate is being repeated on the established iOS 27 validation Simulator.

### Updated native acceptance

- Fresh iPad native output shows all nine patterns at both sizes without clipping.
  Inspected a direct 10-second recording and a 24-frame Solving sequence through
  turns, reverse moves, and rest. Native shapes retain separated dots. Artifacts:
  `.local-output/thinking-orbs-choreography/ipad-native/`. Capture cadence does not
  establish device frame rate. A runtime-tool tap that did not change Pause was
  excluded from pause evidence; the passing native XCTest checks establish that behavior.
- The full iOS 27 gate passed **2,105 tests**, zero failures and skips. Bundle:
  `.local-output/tests-all-20261008T150243Z-71594.xcresult`.
- Hosted iOS 26.5 UI tests passed **10 tests**, zero failures and skips, using the
  prepared unsigned test build without rebuilding. They cover normal Home, all
  lifecycle cases, real-system Reduce Motion, native cancellation, and the accessibility
  audit. The original system setting was restored. Bundle:
  `.local-output/thinking-orbs-choreography/reduce-motion/ui-ios26.xcresult`.
  This passing hosted run does not establish the cause of the earlier unhosted stall.

### Current acceptance limits

- Exact paused/offscreen Canvas callback counts and surrounding-view invalidation
  remain unverified. A bounded SwiftUI trace failed with `Hitches is not supported
  on this platform`. A Time Profiler plus SwiftUI fallback failed to start recording;
  system logs report `Device disconnected while trying to start tap`. No usable trace
  resulted. No security setting was changed. Commands and diagnostics are in
  `.local-output/thinking-orbs-choreography/runtime/evidence.md`.
- Next profiling check: use a functioning Instruments host to inspect SwiftUI All
  Updates across settled active, paused, offscreen, and background intervals. Sampling
  alone cannot prove zero renderer callbacks. Fewer batches do not prove lower CPU time.
- VoiceOver speech and hardware-keyboard focus traversal remain unobserved. Native
  accessibility audits and semantic labels passed, but they are different evidence.
- Physical-device energy and frame-rate performance remain explicitly unverified.
  OpenSpec task 4.2 stays open; this change has not been archived or marked ready to merge.

### Final choreography gate

- `VEYRANDI_ANALYSIS_JOBS=8 ./tools/analyze.sh` passed. The fresh unsigned test build
  and semantic analysis cover all **658 first-party Swift files**, with zero violations.
  The scan was slow while other validation jobs used the same host; no unrelated job
  was stopped and no analysis scope or quality floor was reduced.
  Full log: `.local-output/thinking-orbs-choreography/analyze.log`.
  Compiler inputs and group logs: `.local-output/static-analysis.6bCSnP/`.
- The analyzer build also satisfies the unsigned app build check. Its prepared test
  products were reused for the passing iOS 27 snapshot comparison.
- Final strict OpenSpec validation and `git diff --check` passed. All implementation,
  regression, snapshot, and evidence slices were committed and pushed to PR #7.
  The current manual acceptance limits above remain explicit; no merge or publication
  was performed.

## Owner waiver (2026-11-02)

- Waived by owner 2026-11-02: task 4.2 needs real-device VoiceOver speech, keyboard focus and energy or frame-rate observation. These were not observed; Time Profiler did not start. The full gate (task 4.3) was done before.
- No device result is claimed.
