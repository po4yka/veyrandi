# Evidence

Date: 2026-11-29 and 2026-11-30. Branch `claude/lumen-chip-audit-bbe89c`, with `origin/main` (the light optics) merged; the last column of each check is for that merged tree. Logs are in `.local-output/chip/` and `.local-output/` of the worktree; they are local and not in Git.

## Checks

| Check | Command | Result |
| --- | --- | --- |
| Spec structure | `./tools/openspec.sh validate replace-sentence-chip-with-light-bead --strict --no-interactive` | Valid |
| All specs | `./tools/check-specs.sh` | Exit 0 |
| Token gate | `python3 tools/color_tokens.py --check --gate` | Exit 0 |
| Tool tests | `mise exec -- python3 tools/run-python-tests.py` | Exit 0, 607 tests. Without `mise exec` four tests of the check command fail on the Node version; that is the shell, not this change |
| Lint | `mise exec -- ./tools/lint.sh` | Exit 0 on the merged tree (`prod-lint-10.log`) |
| Project graph | `mise exec -- python3 tools/verify-project.py` | Exit 0 |
| Host tests | `VEYRANDI_SIMULATOR_ID=9B17C7C2-1B27-4B80-B34A-0BBE481032EE ./tools/test-ios.sh unit VeyrandiMotionTests/LumenChipMathTests VeyrandiCardTests/<12 suites and the catalog test> VeyrandiTypographyTests/FontRegistrationTests "VeyrandiTypographyTests/trackingScalesWithTheFont()" VeyrandiShellTests/NativeEntityMarkTests` | Exit 0: 10, 56, 5, and 7 tests passed (`tests-unit-20261129T133136Z-60363.log`). After the review fixes, `LumenChipMathTests`, `DifferenceValuesTests`, `DifferenceRegressionTests`, `DifferenceCardRenderTests`, and `NativeBudgetOverSentenceTests` ran again: exit 0, 11 and 12 tests (`tests-unit-20261129T145447Z-67482.log`). On the merged tree, with `NativeEntityMarkTests`: exit 0, 30 of 30 (`tests-unit-20261129T184246Z-63637.log`) |
| Snapshot recording | `VEYRANDI_SIMULATOR_ID=9B17C7C2-1B27-4B80-B34A-0BBE481032EE ./tools/record-snapshots.sh` | Three runs, each with 36 candidates verified. Against `main`, nine Difference card references changed and four are new; the shell, orb, Error, Hidden, Incomplete, hero overflow, and long name references of the last run did not change. Each changed image was inspected after the first run and again after the last run |
| Snapshot comparison | `VEYRANDI_SIMULATOR_ID=9B17C7C2-1B27-4B80-B34A-0BBE481032EE ./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DifferenceCardSnapshotTests` | First references: exit 0, 17 of 17 (`tests-snapshot-20261129T143732Z-26840.log`). Final references, on the merged tree: exit 0, 17 of 17 (`tests-snapshot-20261129T200823Z-41894.log`) |
| Simulator build | `xcodebuild -project Veyrandi.xcodeproj -scheme Veyrandi -destination "platform=iOS Simulator,id=232863D3-72F2-4594-AA66-64C046ECC3AD" -derivedDataPath .local-output/dd build` | Exit 0 (`prod-build-12.log`); the app ran on the Simulator `iPhone 18 Pro iOS 27.0 lumen-chip`. This build has each review fix except the display padding of a right-to-left sentence, which the snapshot lane built and rendered. On the merged tree a signed build into the test products ran with exit 0 (`final-build.log`) and the app showed the Overview root with the new light in light and dark appearance (`sheet-veil.png`) |

The snapshot lane ran on a Simulator of this session, `iPhone 17 iOS 27.0 lumen-chip`, because the shared iPhone 17 had a build of another session. It has the device type and the runtime build of the profile `xcode27.1-ios27.0`, and the profile check of the runner accepted it.

## Scenarios

| Scenario | Evidence |
| --- | --- |
| Category chip; punctuation after a category chip | `testCardValuesEnglish`, `testCardValuesRussian`, `testCardValuesDark`, `testCardPageDark`, `testCardEstimate`, `testCardAccessibility3`, `testSentenceChipLarge`; Simulator images of the lab page and of the Overview root in light and dark appearance (`sheet-roots.png`, `p3-light-1.png`, `p3-dark-1.png`) |
| Uncategorized and account chips | `testCardUncategorized`, `testSentenceAccountChip` |
| Right-to-left sentence | `testSentenceRightToLeft`; host test `mirror`; the lab row in dark appearance (`p2-dark-2.png`) |
| Increase Contrast | `testSentenceIncreaseContrast`; host test `formSelection`; a Simulator image with the Increase Contrast setting (`sheet-forms.png`, left) |
| Reduce Transparency | Host test `formSelection`; a Simulator image with the Reduce Transparency setting (`sheet-forms.png`, right). A hosted snapshot has no trait for this setting, so no reference image exists |
| Long name, accessibility text size | `testCardLongNameNarrow`, `testCardLongNameWide`, `testCardAccessibility3` |
| Text of the sentences with the colon | `DifferenceValuesTests`, `DifferenceLargestTests`, `DifferenceRegressionTests`, `DifferenceRussianTests`, `catalogHasBothLanguages()` |
| Another category (the cast) | A screen recording of the lab page, which shows the production `SummarySentence`, cut into frames at 30 frames each second in light and dark appearance (`sheet-cast.png`, and `sheet-cast-final.png` for the plain cast and the cast in an animation of the caller): the bead in two colors behind a curved line, the old letters out of focus, the new letters behind the front, and on the next line the old amount gone before the new amount shows. Host tests `firstFrame`, `lastFrame`, `frontAndTurn`, `laterLines`, `memory` |
| First view and state change | On the Overview root a change from September to August changes the state to No records: the text changes with no cast (Simulator, observed). `memory` test: the first entry keeps no old entry |
| Reduce Motion | `memory` test: with no animation no old entry is kept. Not observed on a Simulator |
| Chip light contrast | `test_chip_light_too_strong_for_the_name`, `test_chip_light_needs_a_lighter_dark_value`, and the stored values pass the gate |
| Chip text face | `TypographyTests` compile with no chip styles; the candidates show the name in the sentence face |

## Review

An independent read-only review of the change gave sixteen findings. Corrected: an animation of the caller moved the progress back (the frame of the change removes it; a lab control plays this case); the old bead stayed complete when the new bead was at another place (it fades in the last part of its turn); the flat fill and the gate used different color mixing; the light values were copied by hand (a host test compares them); the display padding did not follow the text size; two places decided if a chip is open; the bead at rest was a polygon; the Story sentence gave the wrong mark to the fit check. A self-review found one more point before the report came: a flag that `body` set could stay set, so the start of a cast now comes from view state. Not changed, with the reason: the old entry stays in memory until the next change (one entry, no cycle); `@Environment(\.self)` stays, because the dark value of a category color needs the full environment; a label chip keeps the system tertiary fill with Reduce Transparency, as before; the per-frame cost is a gap below.

The snapshot candidates of the second run showed one more defect: in a right-to-left layout the sentence was 20 pt to the right of its place. SwiftUI moves a text with a renderer by the sum of the horizontal display padding there; the sticker had the same offset. The renderer has no horizontal display padding in a right-to-left layout, and `testSentenceRightToLeft` now holds the place.

## Gaps

- **The merged tree.** After the merge of `main`, the lint, the spec check, the token gate, the chip host tests, the snapshot class, and a Simulator build ran again. The tool tests and the other host suites of the first run did not run again; their inputs did not change in the merge.
- **No device.** Each image is from a Simulator. Gate 7 of the integration record (the owner look on the device in motion) is a separate step.
- **The cast in the Overview hero was not seen.** The example book has records in one month only, so a period change gives a change of state, not a change of chip. The lab page uses the same production view.
- **No frame measurement of the cast.** It draws two sentences with a blur for each letter of the wave for 0.45 s.
- **The cast in a right-to-left layout and with Dim Flashing Lights was not recorded.** The code paths are the mirrored geometry and one flag.
- **An interrupted cast** starts again from the complete chip; the continue rule of the record is not built.
- **Earlier snapshot profiles** (`xcode27-ios26.5`, `xcode27-ios27`) keep their old references; their toolchains are not installed.
- **No UI test** reads the new English sentence; no UI test source contains the old text.
