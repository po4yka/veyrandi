# Evidence

Source: the working tree on `main` at `b7e59209` plus the uncommitted edits of this change. Date: 2026-11-22.

## Token and color set (task 1.1)

- `python3 tools/color_tokens.py --write --target colorsets`: wrote `LumenVeil.colorset` with alpha 0.600 light, 0.550 dark, 1.000 for the two Increase Contrast modes.
- `python3 tools/color_tokens.py --check --gate`: exit 0.
- `python3 -m pytest -q tools/tests/test_code_quality.py tools/tests/test_color_tokens.py tools/tests/test_color_asset_parity.py tools/tests/test_design_md_colors.py`: 50 passed, 80 subtests passed.

## Contrast arithmetic before the build (task 1.2)

A Python copy of the arithmetic of `LumenAuroraContrastTests` gave these lowest values over each aurora mix (default palette). All lowest values are in the surplus mood.

| Veil | Mode | Secondary ink | Tint | Income | Warning | Overspend |
| --- | --- | --- | --- | --- | --- | --- |
| 0.60 | light | 5.08 | 6.03 | 4.96 | 5.49 | 5.86 |
| 0.55 | dark | 6.45 | 7.47 | 8.16 | 7.44 | 7.23 |
| none (open page) | light | 4.53 | 5.00 | 4.12 | 4.55 | 4.86 |

Finding outside this change: the income color on the open page, with no veil, has 4.12 to 1 in light appearance over the strongest surplus aurora. The veil contract does not cover text on the open page.

## Lint (task 3.4)

- `./tools/lint.sh`: exit 2 with six findings, all in files that this change does not edit (`App/NativeAppView.swift`, `App/NativeFirstLaunchView.swift`, `App/NativeStoreConfiguration.swift`, `UITests/NativeOverviewTests.swift`). No finding names a file of this change, and `native_surface_material` reports nothing.
- `tools/tests/test_code_quality.py` runs the new rule on a material fill and on `glassEffect` and expects a finding for each: passed.

## Contracts (task 4.2)

- `./tools/openspec.sh validate add-app-navigation-shell --strict --no-interactive`: valid.
- `./tools/openspec.sh validate add-veil-and-glass-surfaces --strict --no-interactive`: valid.

## Swift tests (tasks 1.2, 1.3, 3.2)

All runs use the dedicated Simulator `Veyrandi Tests` (iPhone 18 Pro Max, iOS 27.0).

- `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests`: 4/4 tests passed (the aurora test, the veil test for each mood and appearance and each palette tint, the Increase Contrast test, the Reduce Transparency test).
- Negative control: with `veilAlpha.light` set to 0.05 the same command failed with three issues, one for each mood in light appearance (`textKeepsItsContrastOnTheVeil`). The token was then restored and the gate passed.
- `./tools/test-ios.sh ui` with `NativeChartTests/testBudgetPaceChartAndBarsAppearForAnExpenseLimitBudget`, `NativeEntryTests/testDuplicateAndTrashUndoAreReachableFromTheApp`, and `NativeBudgetEnvelopeTests/testEnvelopeBudgetShowsCheckAndUndoesCreationAndRemoval`: 3/3 passed on the final source.
- History of that run: the chart test failed two times while `lumenFloating` put the glass effect on the banner itself. The glass took the tap that the test sends to a budget row under the banner. With the glass as a background that takes no touch, the test passes. The other six `NativeChartTests` cases passed on the earlier source and were not run again.
- `mise exec -- python3 tools/run-python-tests.py`: 487 tests, 0 failed workers. Without `mise exec` four cases of `test_test_lanes.py` fail on the Node version of the shell; they do not read this change.

## Simulator captures (tasks 2.1, 2.3, 3.1, 3.3, 5.2)

Captured with AXe from an ad-hoc Simulator build with example data (`-native-test-demo`). The images are in `.local-output/glass-research/shots/` and are not tracked.

| Scenario | Observed |
| --- | --- |
| Aurora shows through a card | Overview tiles in light and dark appearance take the color of the aurora behind them |
| Root list section | Transactions, Planning, Capital, and Analytics sections are translucent in light and dark appearance |
| No shadow | No shadow around a card in light appearance |
| Reduce Transparency | Overview tiles and Planning sections are opaque white |
| Increase Contrast | Overview tiles and Transactions sections are opaque, with the plain edge |
| Undo banner | "Moved to Trash" with Undo and Close on Liquid Glass above the Transactions list |
| Places card | The card of the Places report is Liquid Glass above the map |
| Swiped row | "Move to Trash" stays legible; the swiped row shows a square edge while it is open |

Not observed:

- The budget undo banner as an image. It uses the same surface as the record banner, and its UI test passed.
- Reduce Transparency on the glass elements as an image.

Findings from the captures:

- The example-data band was an opaque white row in the four list roots. It now sits on the open page, as on the Overview root (see design.md, decision 3).

## Snapshot lane (task 5.1)

- First run, on `Veyrandi Tests`: exit 1 before the tests, "Unsupported snapshot environment". The cause was the device type only: the profile `xcode27.1-ios27.0` needs an iPhone 17, and `Veyrandi Tests` is an iPhone 18 Pro Max. The owner approved one new Simulator, `Veyrandi Snapshots` (iPhone 17, iOS 27.0). No profile and no repository file changed for this.
- A separate session ran the lane on a copy of the working tree before the "Debt closure" edits: 34/34 passed.
- Final run, in this checkout after the "Debt closure" edits and the lint fixes in `App/` and `UITests/`: `VEYRANDI_SIMULATOR_ID=30A0FEC0-94FA-441C-BCBA-5622898B4E8C ./tools/test-ios.sh snapshot`: exit 0, 34/34 passed. No candidate was recorded and no baseline changed: no baseline shows a Lumen card, a root list row, or a glass surface.

## Independent review

A read-only reviewer read the whole patch. Fixed from its report: the veil no longer reaches the pushed Accounts page (`NativeAccountList` gets an explicit `onRoot` flag); the open record row keeps the veil in Select mode; a Swift test resolves the veil with Increase Contrast; the lint rule also finds the `Material.` forms.

The four items that this review left open (the chart break, the trend end dot, the trip card ground, and `.bar` in the lint rule) are closed in "Debt closure" below.

## Lint, final source

- `./tools/lint.sh`: exit 2, the same six findings in the four files that this change does not edit. Another session then fixed those files; the passing run is in "Debt closure" below.

## Thinner veil (owner request, 2026-11-22)

The owner saw the captures at 0.60 light and 0.55 dark and asked for a more translucent veil. The values are now 0.40 light and 0.35 dark.

- Python copy of the contrast arithmetic, lowest pair for each value: light 0.25 gives 4.45 (income, surplus mood), 0.30 gives 4.52, 0.40 gives 4.66; dark 0.35 gives 6.12 (secondary ink, surplus mood). The floor in light appearance is 0.30.
- `python3 tools/color_tokens.py --check --gate`: exit 0.
- `python3 -m pytest -q tools/tests/test_color_tokens.py tools/tests/test_color_asset_parity.py tools/tests/test_design_md_colors.py`: 37 passed, 64 subtests passed.
- `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests`: 4/4 passed.
- Captures of the Overview tiles and the Transactions root, before and after, in light and dark appearance: `veil-compare-light.jpg` and `veil-compare-dark.jpg` in `.local-output/glass-research/shots/`.

Finding: in dark appearance at 0.35 the sections of a root list have almost no visible boundary, because a list section has no lit edge. The Overview cards keep their edge. The owner accepted 0.40 light and 0.35 dark on 2026-11-22 after these captures, with this finding known. The token checks and the contrast test above ran on these values, so task 5.3 is done.

## Design review (task 5.4)

The `design-review` skill ran on the final source and the captures, through the read-only design reviewer. Verdict: passes with minor findings; no blocker and no major finding. `python3 tools/screen_text_lint.py --check`: exit 0. No screen text changed.

The three items that this review recorded as debt (the swiped row, the map pin labels, and the banner above the Places card) are in "Debt closure" below.

Questions for the owner; DESIGN.md does not decide them:

- The Analytics lead (the Week, Month, Year control and one figure) now has a veil. Section 9 puts a block with one figure on the open page.
- The Places card holds place details and amounts on Liquid Glass. It floats, so the glass rule applies, and it has content, so "glass is not a content surface" also applies.

Not judged: the largest text sizes and Russian, Reduce Transparency on the glass elements, and VoiceOver.

## Debt closure

Source: the working tree after the edits of this section. Date: 2026-11-22. Devices: `Veyrandi Tests` (iPhone 18 Pro Max) and `iPad Pro 13-inch (M5)`, ad-hoc Simulator build with `-native-test-demo`. The captures are in `.local-output/veil-debts/` and are not tracked.

| Item | Result | Capture |
| --- | --- | --- |
| Selected row on iPad (task 2.3) | Closed with no code change. The open record row shows the system selection highlight in light and dark appearance, and the other rows are veils. The `nil` row background of the row wins over the veil of its `Group`. | `ipad-tx-selected-light.png`, `ipad-tx-selected-dark.png` |
| Swiped row | Accepted debt. On the same build, a launch flag gave the rows the system background for one run; the flag is not in the final source. With the system background, the swiped row becomes a rounded, highlighted shape, and the next row loses its rounded top corners. With the veil, the swiped row keeps a square trailing end, and the next row loses the same corners. `listRowBackground` gives a view no swipe state, so SwiftUI cannot round the open row. The action stays legible in each case. On iPad the action sits on the open page. | `swipe-system-vs-veil.png`, `ipad-tx-swipe-light.png`, `ipad-tx-swipe-dark.png` |
| Chart break | Fixed. The break is a gap that removes the column in the compositing group of the plot (`outlierBreaks` in `NativeOverviewDailyChart.swift`), so the surface under the plot shows in it. A chart mark has no blend mode, so the breaks are a chart overlay. The gap shows the veil in light and dark appearance and the opaque card with Reduce Transparency and Increase Contrast. The other marks, the selection, and the axis did not change in the captures. | `chart-break-light-before.png`, `chart-break-after.png`, `chart-trend-rt-ic.png` |
| Trend end dot | Fixed. The ring removes the line and the halo under it in the compositing group of the trend line (`LumenTileTrend.swift`), so it shows the surface of the tile in each mode. | `trend-dot-light-before.png`, `trend-dot-after.png`, `chart-trend-rt-ic.png` |
| Trip card ground | Left as it is. The trip card sits in the veil of the "Trips and events" block. Its ground is opaque, so it is not a second veil: it is the one surface in that veil, as the `raised` cell of section 9. It reads as one object in light and dark appearance. | `trip-light.png`, `trip-dark.png` |
| Map pin labels | Fixed. The amount label uses `lumenFloating(in: .capsule)`; the suppression and the note are removed. Glass draws in a map annotation, and a pin stays selectable. A selected label keeps its solid fill. Map content is not a view, so the pins cannot share one `GlassEffectContainer`: each label has its own glass. | `places-pins-glass.png` |
| Banner above the Places card | Fixed. The stack measures its undo banner and gives the height to its pages (`nativeRecordUndoBannerHeight`); the Places card moves up by that height. The text, actions, identifiers, and timing of the banner did not change. | `places-banner-light.png`, `places-banner-dark.png`, `places-pin-selected-light.png` |
| `.bar` in the lint rule | Fixed. The rule finds `.bar` as the first argument of a call. The unit test has a `.background(.bar)` sample, and the row in `docs/code-quality.md` is updated. |  |

Commands on the final source:

- `./tools/build.sh`: exit 0.
- `xcrun swift-format lint --strict` on the nine changed Swift files: exit 0.
- `VEYRANDI_SIMULATOR_ID=AF6AC7CA-3B4E-4CEB-BBD0-38FC1A8EC1EC ./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests`: exit 0, 4/4 passed.
- `./tools/test-ios.sh ui VeyrandiUITests/NativeChartTests VeyrandiUITests/NativeEntryTests/testDuplicateAndTrashUndoAreReachableFromTheApp VeyrandiUITests/NativeBudgetEnvelopeTests/testEnvelopeBudgetShowsCheckAndUndoesCreationAndRemoval`: exit 0, 8/8 passed.
- `python3 -m pytest -q tools/tests/test_code_quality.py`: 13 passed, 16 subtests passed.
- `./tools/lint.sh`: exit 0 (task 3.4).
- `./tools/openspec.sh validate add-veil-and-glass-surfaces --strict --no-interactive`: valid.

A read-only reviewer read the patch of this section and reported no defect.

New debt and findings:

- Four edge bars keep the system bar material under a suppression with its reason: the footer of `NativeChangePreviewSheet`, the composer of `AskAIPage`, and the two banners of `NativeSharingPresentation`. The lint rule now finds them. They move with the pushed pages and sheets.
- On iPad, the Transactions list is in the sidebar column, where a list section has no rounded shape. Each veil row was a square block there, next to the rounded selection (`ipad-tx-selected-light.png`). Closed in "Owner decisions, second round" below.
- The pin labels show amounts on glass. This is the same owner question as the Places card.
- Not verified: the cost of one glass for each pin with many places (the example data has two), and the budget undo banner next to the Places card (it shows on the Planning root only).

## Parent checks after the sub-sessions

- `./tools/lint.sh` in this checkout: exit 0. A separate session fixed the six earlier findings by moving code into `App/NativeMountComposition.swift`, `App/NativeOpenFailure.swift`, `App/NativeStoreLog.swift`, and `UITests/NativeOverviewCustomizationTests.swift`, with the regenerated Xcode project. Those files are not part of this change.
- The parent looked at `ipad-tx-selected-light.png`, `ipad-tx-selected-dark.png`, `places-banner-light.png`, `places-pins-glass.png`, `chart-break-after.png`, and `trend-dot-after.png`: each shows the result that "Debt closure" states.

## Owner decisions, second round

Source: the working tree after the edits of this section. Date: 2026-11-22. Devices: `Veyrandi Tests` (iPhone 18 Pro Max, iOS 27.0) and `iPad Pro 13-inch (M5)` (iOS 27.0). The captures are in `.local-output/veil-debts/`, with the prefix `r2-`, and are not tracked.

Approach: one section surface in `Sources/VeyrandiUI/DesignSystem/LumenListSurface.swift`. Each row draws its part of the rounded rectangle of its section, with the fill and the lit edge of a card, and clips the part that joins a neighbor. `lumenListRows` reads the sections of its content and gives each row its place. The record rows of Transactions state their place with `lumenSwipeRow`, so that long list stays lazy.

| Task | Result | Capture |
| --- | --- | --- |
| 6.1 Analytics lead | The lead is outside the veil group and uses `lumenOpenRows`: no row surface and no separator. The other sections keep the veil. Its identifiers and its order in the list did not change. | `r2-analytics-light.png`, `r2-analytics-dark.png` |
| 6.2 Lit edge | Each section of the four root lists has one veil with the edge of a card: lit from the top, and the plain 1.5 pt edge with Increase Contrast. In dark appearance at 35 % a section has a visible boundary. The fill is opaque with Reduce Transparency and Increase Contrast. The layout of the roots did not change against the earlier captures. | `r2-tx-light.png`, `r2-tx-dark.png`, `r2-tx-rt-light.png`, `r2-tx-rt-dark.png`, `r2-tx-ic-light.png`, `r2-tx-ic-dark.png`, `r2-planning-light.png`, `r2-planning-dark.png`, `r2-capital-light.png`, `r2-capital-dark.png` |
| 6.3 Rounded rows on iPad | Beside the record pane, each row has its own veil with the 26 pt radius of the system selection shape (`Lumen.rowRadius`). The open record row keeps the system selection highlight. | `r2-ipad-tx-selected-light.png`, `r2-ipad-tx-selected-dark.png` |
| 6.4 Swiped row | On iOS 27 a swiped record row has its own rounded veil while its actions show, and returns to its part of the section when they close. The row uses native `swipeActions`; the iOS 27 overload with `onPresentationChanged` reports the state, behind `#available(iOS 27, *)`. On iOS 26 the row keeps the square end: that path was not observed (an iOS 26.5 runtime is installed, but no device of it exists). | `r2-tx-swipe-light.png`, `r2-tx-swipe-dark.png`, `r2-ipad-tx-swipe-light.png`, `r2-ipad-tx-swipe-dark.png` |

Tried for the swiped row and rejected: the geometry of the row background does not change during a swipe, so a row cannot measure its own swipe; `onAppear` of an action fires when the actions show, but `onDisappear` does not fire when they close. Not tried: a search of the UIKit cell for its swiped state, because it depends on a private view tree.

Runtime checks of the section re-wrap, after the independent review named them as risks: a tap on a day of the Planning agenda still scrolls the list to that day (`r2-planning-scroll.png`); the "Next payment" caption of a debt still shows on Capital; a swipe and Delete on a draft still open "Delete this draft?", and the delete works.

Commands on the final source:

- `./tools/build.sh`: exit 0.
- `xcrun swift-format lint --strict` on the changed Swift files: exit 0.
- `./tools/lint.sh`: exit 0.
- `VEYRANDI_SIMULATOR_ID=AF6AC7CA-3B4E-4CEB-BBD0-38FC1A8EC1EC ./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests`: exit 0, 4/4 passed.
- `./tools/test-ios.sh ui` with `NativeChartTests`, `NativeEntryTests/testDuplicateAndTrashUndoAreReachableFromTheApp`, `NativeBudgetEnvelopeTests/testEnvelopeBudgetShowsCheckAndUndoesCreationAndRemoval`, and `NativeRecordPageTests/testRowMenuSelectsAndBatchEditWritesEveryRecordOnce` (it swipes a Transactions row): exit 0, 9/9 passed.
- `VEYRANDI_SIMULATOR_ID=E60BDED3-49BB-48C1-A32C-B52C1E9054B2 ./tools/test-ios.sh ui` with the two record-pane cases of `ShellIPadWorkspaceTests`: exit 0, 2/2 passed.
- `./tools/openspec.sh validate add-veil-and-glass-surfaces --strict --no-interactive`: valid.

The captures of tasks 6.1 to 6.4 ran before a last edit that only moved the row action builders of `TransactionsRoot` to `TransactionsRoot+RowActions.swift` for the file length limit. The tests and the runtime checks ran after it.

Debt and limits:

- Only the record rows of Transactions track their swipe. A draft row, and each other row with swipe actions in a root list, keeps the square end while it is open (`r2-tx-draft-swipe.png`).
- `lumenListRows` reads each row of its content, so it is not for a long list; such a list states the place of each row.
- A view modifier on a `Section` in the content reaches the rows through the new section. `.id`, `.task`, and `.confirmationDialog` were checked at runtime as above; no other case was found.
- Not verified: the iOS 26 path, VoiceOver actions of a swiped row by ear, the largest text sizes, and Russian.

Parent checks on the final source of this section:

- `./tools/lint.sh`: exit 0.
- `VEYRANDI_SIMULATOR_ID=30A0FEC0-94FA-441C-BCBA-5622898B4E8C ./tools/test-ios.sh snapshot`: exit 0, 34/34 passed; no baseline changed.
- The parent looked at `r2-tx-dark.png`, `r2-tx-swipe-light.png`, `r2-analytics-light.png`, and `r2-ipad-tx-selected-light.png`: each shows the result that the table states.
