# Evidence

Each entry gives the command, its exit code, and the result. Logs and captures are in the ignored folder
`.local-output/surface-foundation/` of the work tree; they are not in the repository.

## Slice 1: contrast gate and design system (2026-11-24)

Simulator: `Veyrandi surface-foundation`, iPhone 17, iOS 27.0, a dedicated device. Revision: the work tree of
branch `claude/surface-foundation-814742` before its commits.

### 1. Contrast gate

| Task | Command | Exit code | Result |
| --- | --- | --- | --- |
| 1.1, 1.2, 1.3, 1.4 | `./tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests VeyrandiShellTests/LumenLoopTests` | 0 | 13 of 13 tests passed |
| 1.1, 1.2, 1.3 | The same command for `LumenAuroraContrastTests` with three lowered inputs: `status.pos` `#057836`, slate `neutral` `#7A8187`, and `LumenBackdrop.increasedContrast = 1.0` | 1 | The test fails and names each pair: "income on the page" 4.11 to 4.14, "slate chart neutral on the page" 2.89 to 2.92, "income on the page with Increase Contrast" 6.87 to 6.95. The inputs were restored after the run |
| 1.2 | `python3 tools/color_tokens.py --write --target colorsets` | 0 | Five color sets written |
| 1.2 | `python3 tools/color_tokens.py --check --gate` | 0 | No finding |
| All | `./tools/test-ios.sh unit VeyrandiShellTests` | 0 | 952 of 952 tests passed |

New colors, light appearance only, because the pair was below its floor on the open page:

| Token | Before | After | Lowest contrast before |
| --- | --- | --- | --- |
| `status.pos` | `#057836` | `#057032` | 4.12 as text on the page |
| Slate `neutral` | `#7A8187` | `#777D83` | 2.90 as a mark on the page |
| Sage `neutral` | `#798281` | `#767E7D` | 2.9 as a mark on the page |
| Stone `neutral` | `#837F7C` | `#7F7B78` | 2.9 as a mark on the page |
| Graphite `neutral` | `#808080` | `#7C7C7C` | 2.9 as a mark on the page |

Notes:

- The track and the category tile mix are checked as grounds: each category color keeps 3:1 on its tile
  (`Lumen.tile`) and on the track (`Lumen.track`), and both come from the opaque card color. Section 9 exempts
  the track against its surface, so the test does not check the track as a mark on the page.
- The aurora strength for Increase Contrast is `LumenBackdrop.increasedContrast` (0.4). The test
  `increaseContrastNeedsTheWeakerAurora` shows that a strength of 1 is below 7:1.
- **Task 1.4 stays open.** The case for the system `.secondary` style exists and runs. In light appearance the
  system secondary label is below 4.5:1 on each surface: 3.04 on the page, 3.20 on the veil, 3.43 on the opaque
  card. A token cannot correct a system color. The test keeps the case as a known issue for light appearance;
  dark appearance passes. The correction is `Lumen.secondaryInk` in place of `.secondary` on each Lumen
  surface. Owner decision (2026-11-24): each screen slice makes this replacement on the screens that it
  moves; about 200 uses exist.

### 2. Design system

| Task | Check | Exit code | Result |
| --- | --- | --- | --- |
| 2.1 | Capture `cap/05-pop-mid.png` during an interactive pop (`axe drag` from the left edge, capture at 3 s of 5 s) | 0 | The neutral light moves with the pushed page; the root keeps its own light below |
| 2.2 | Captures `cap/10-detail-a.png` (pushed page with `lumenPage()`) and `cap/12-sheet-a.png` (sheet with `lumenSheet()`) | 0 | The page shows the neutral light and the veil; the sheet shows the section veil and no backdrop |
| 2.2 | `./tools/analyze.sh --changed-since HEAD` | 1 | One compiler warning in `Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift:216`, a file that this change does not touch and that has the warning on `main`. No finding in a changed file |
| 2.3 | Captures `cap/10-detail-a.png`, `cap/51-dark-detail.png` | 0 | A rounded rectangle banner and a capsule in one `LumenFloatingGroup`; the text of each is readable |
| 2.4 | Captures `cap/61-overview-2.png` and `cap/63-split-column.png` of the Overview root with the example book | 0 | The gap of the split column (702 EUR) has the pixel value of the veil next to it: (228, 238, 248) in the gap and beside the column |
| 2.5 | `LumenLoopTests` in the first command above | 0 | The stopped loop keeps its frame and continues from it |
| 2.5 | Captures 2 s apart, pixel difference in the area above the sheet | 0 | Pushed page: 2 518 957 changed values (the loop runs). Sheet open: 0 (the loop is stopped). Sheet closed: 2 468 861 (the loop runs again) |
| 2.5 | Captures with Reduce Motion, `cap/20` to `cap/24` | 0 | No change between two captures on the root and on the pushed page: the loop does not run |
| All | Captures with Reduce Transparency (`cap/30`, `cap/31`), Increase Contrast (`cap/40`, `cap/41`), dark appearance (`cap/50` to `cap/52`) | 0 | Opaque cards with Reduce Transparency; a weaker aurora and outlined cards with Increase Contrast |

The captures used a temporary debug screen in the app, with a root, a pushed page, and a sheet from the new
design system API. It is not in the repository. The Lumen previews compile; nobody opened them in Xcode.

**Task 2.2 stays open** until the analysis lane passes. The cause of its failure is outside this change.

Limits of this slice:

- No screen outside the design system uses the new API. The five roots keep `NativeTileMix` and their track;
  `Lumen.tile` and `Lumen.track` are ready for the screen slices.
- With Reduce Motion, the light of a pushed page fades in over the reduced duration and the loop does not
  run. The system transition still moves the page. A cross-fade with no movement needs a decision on the
  navigation transition, in the detail page slice.
- A page finds a presentation above it through the tint dimming of the system. A sheet that does not dim the
  page below (background interaction enabled) does not stop the loop. An alert and a menu also stop it.
- The first try of the two glass forms put the glass in a background, and the glass container drew it above
  the text (`cap/03-detail-a.png`). The forms now apply the glass effect to the content.

### Other checks

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` | 0 | No finding |
| `./tools/test-ios.sh snapshot` | 0 | 34 of 34 tests passed, comparison mode |
| `MISE_XCODEGEN_VERSION=2.46.0 python3 tools/verify-project.py` | 0 | The project matches `project.yml` |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | The change is valid |

After the merge of `refs/heads/main` (`b79ec1a6`) into the branch: `./tools/lint.sh` 0;
`./tools/test-ios.sh unit VeyrandiShellTests` 0, 953 of 953 tests; `./tools/test-ios.sh snapshot` 0, 34 of 34
tests; the token gate 0; the project check 0; the OpenSpec validation 0. After the second merge (`3ffe4584`),
whose inputs for this change are the project file and the app build: the project check 0; `./tools/lint.sh` 0;
the focused tests of the first table 0, 13 of 13 tests; the OpenSpec validation 0.

Independent review: a static review of the patch found no blocker. Its two findings, a wrong comment about
padding and a wrong comment about `.secondary` in dark appearance, are corrected. Its doubt about the tile
color in dark appearance became a test expectation: the tile equals the card mix of its appearance.

## Slice 3: detail pages (2026-11-25)

Simulators: `Veyrandi detail-pages` for the test lanes and `Veyrandi detail-pages capture` for the captures;
both iPhone 17, iOS 27.0, dedicated devices. Revision: the work tree of branch `claude/kind-babbage-fc2eb5`
on `main` at `9a72e257`, before its commit. Logs and captures are in the ignored folder
`.local-output/detail-pages/` of the work tree.

### Pages

| Page | View | Change |
| --- | --- | --- |
| Record | `NativeTransactionDetail` | `lumenPage()`, each section on the veil with `lumenListRows()` |
| Account | `NativeAccountDetail` | The same; the title chip stays on the open page |
| Budget | `NativeBudgetDetail` | The same; the UIKit viewport of the list has no fill |
| Goal | `NativeGoalDetail` | The same |

On these pages and in the sections that they show, each header, footer, value of a labeled row, and caption
uses `Lumen.secondaryInk`. No text, action, identifier, or financial value changes.

### 2.2 Lumen previews

| Check | Exit code | Result |
| --- | --- | --- |
| Xcode preview render of `Lumen+Previews.swift`: "Sheet sections", "Neutral light, dark", "Pushed page and glass forms" | 0 | Each preview renders with no error. The sheet shows its section on the veil with no light; the neutral light shows behind the sheet. Images: `previews/` |
| `./tools/analyze.sh --changed-since HEAD` | 0 | See the table of checks |

The static render of "Pushed page and glass forms" shows the root of its stack; the pushed page of the
preview needs a tap. The captures of the four pages show the neutral backdrop on a pushed page.

### 3.1 and 3.2

| Task | Check | Exit code | Result |
| --- | --- | --- | --- |
| 3.1 | `./tools/analyze.sh --changed-since HEAD` | 0 | No finding in a changed file |
| 3.2 | `axe screenshot` of each page after `axe settings set`: `cap/<page>-light.png`, `-dark.png`, `-reduce-transparency.png`, `-increase-contrast.png`, `-increase-contrast-dark.png`; contact sheets `cap/sheet-<page>.png` | 0 | 20 captures. Each page shows the neutral light and one veil for each section in light and dark appearance. Reduce Transparency gives opaque sections. Increase Contrast gives a weaker light and outlined opaque sections |
| 3.2 | `./tools/test-ios.sh snapshot` | 0 | 34 of 34 tests passed in comparison mode. No baseline shows one of the four pages, so no candidate was recorded |

Checks:

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` | 0 | No finding |
| `./tools/test-ios.sh unit VeyrandiShellTests` | 0 | 956 of 956 tests passed |
| `./tools/test-ios.sh snapshot` | 0 | 34 of 34 tests passed |
| `./tools/test-ios.sh ui` for `NativeTransactionsTests`, `NativeGoalFundingTests`, `NativeRecordPageTests`, `NativeFinancialCaptionContrastTests`, `NativeCapitalAccessibilityTests`, `NativeCardSystemTests` | See "Final revision" below | Each test of these classes passed in the first runs; the final run is below |
| `python3 tools/color_tokens.py --check --gate` | 0 | No finding |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | The change is valid |

### Contrast UI tests on the veil (owner decision of 2026-11-25)

Two tests of `NativePlanningContrastTests` pass on `main` at `9a72e257` and failed with the veil:
`testLightGoalRegularValuesAndMeaningfulCaptionContrast` and
`testLightBudgetRegularLimitAndMeaningfulCaptionContrast`. Cause: the system contrast audit
(`performAccessibilityAudit(for: .contrast)`) reports text on the translucent veil whose contrast is
sufficient (the goal caption, a period header at 17.4:1, the pace caption), and the flat-color reader
`ShellPixelContrast.read` needs one flat ground. No text was below 4.5:1.

Decision (`docs/design/decision-log.md`, rule in `docs/testing.md`, "Contrast on the veil"): on a page with the
veil, the test measures each visible text from its pixels with the floor of 4.5:1, on the real veil.

| Change | Where | Reason |
| --- | --- | --- |
| `assertVeilTextContrast` measures each static text and each button text of the page content, one OCR line at a time, with `ShellPixelContrast.inkRatio` (the one percent of the pixels farthest from the median ground of the line). A text with no readable line fails. A failure names the text and the ratio | `UITests/NativeExactValuePixels.swift`, `Tests/VeyrandiShellTests/ShellPixelContrast.swift` | Replaces the system contrast audit in the light goal test and the light budget test. The small caption "Nov 25 – Dec 24, 2026 · EUR" gives 5.07:1: the reading needs no flat glyph core, which that size does not have |
| The dark budget test keeps its audit and its two admissions; each other contrast issue of the audit is admitted, and `assertVeilTextContrast` runs after it | `UITests/NativePlanningContrastTests.swift` | The admissions hold state that the later steps of the test check |
| `dateInterval` reads each date, the delimiter, and the interval with `inkRatio` | `UITests/NativeExactValuePixels.swift` | The flat-color reader gave 1.06:1 for the delimiter on the veil, the difference of two veil colors |
| `completeLightText`: light canvas floor 230 → 200 | `UITests/NativeExactValuePixels.swift` | Kept. It is a check of the appearance before OCR, not of contrast: the neutral light is behind the title of a pushed page (measured 227), and a dark canvas is below 50 |
| `assertRenderedShellText` and `exactValue` compare with `ShellTextReading.commaSpacing` | `UITests/ShellRenderedText.swift`, `UITests/NativeExactValuePixels.swift`, `Tests/VeyrandiShellTests/ShellTextReading.swift` | Vision reads "Nov 25,2026" for "Nov 25, 2026" on the veil. Only a space after a comma is ignored; the first version ignored each space and is replaced |

The system audit stays for the other audit types (`budgetElementAudits`) and for each page with no veil.

| Check | Command | Exit code | Result |
| --- | --- | --- | --- |
| The comma comparison rejects a truncated or changed value; the ink reading is 21:1 for black on white, below 4.5:1 for `#777777`, and nil for a crop with too few pixels | `./tools/test-ios.sh unit VeyrandiShellTests/ShellVeilTextTests VeyrandiShellTests/ShellTextReadingTests` | 0 | 52 of 52 tests passed |
| Mutation: the goal caption ink at 60 % opacity | `./tools/test-ios.sh ui "VeyrandiUITests/NativePlanningContrastTests/testLightGoalRegularValuesAndMeaningfulCaptionContrast()"` | 1 | The test fails and names the pair: "The text "Saving a goal does not assign cash." has 2.37:1 on the veil; the floor is 4.5:1." The ink was restored after the run |
| Readings of the light budget page | Attachment "Light budget pixel contrast of each text" | 0 | 25 readings; the lowest are the captions at 5.06:1 to 5.94:1, each other text is above 18:1 |
| Final revision | `./tools/test-ios.sh ui` for `NativePlanningContrastTests` and the six other classes of the table of checks | See the result | `NativePlanningContrastTests` 3 of 3, `NativeGoalFundingTests` 2 of 2, `NativeRecordPageTests` 6 of 6, and `NativeCardSystemTests` 4 of 4 passed in one run that the 45-minute limit of the build slot stopped (exit code 137). `NativeTransactionsTests`: exit code 0, 6 of 6. `NativeFinancialCaptionContrastTests` with `NativeCapitalAccessibilityTests`: exit code 1, one failure, see "Known failures outside this slice" |
| Final revision | `./tools/analyze.sh --changed-since refs/heads/main` | 0 | No finding in a changed file |

Limit of the measurement: a row that speaks as one element is also measured line by line from its pixels, so a
reading names the label of the whole element. A button with a symbol and no text is not measured.

Known failures outside this slice:

- `NativeFinancialCaptionContrastTests/testOverviewRegularCaptionsMeetLightContrastFloor()` measures captions of
  the Overview root with the flat-color reader. It is not stable on `main` at `9a72e257`: three runs in a work
  tree of `main` gave pass, pass, and fail (1.08:1). On the branch it passed one time and failed two times
  (1.07:1 and 4.43:1). This slice does not change the Overview root. The root needs the rule of the veil too.
- `NativeAccountRowIdentityTests` fails in the setup form ("Neither element nor any descendant has keyboard focus" at
  `native.setup.opening`). It fails in the same way on `main` at `9a72e257` (`./tools/test-ios.sh ui` for this
  class in a work tree of `main`, exit code 1).

Corrections during the slice:

- The budget list is in a UIKit host that gets a copy of the environment only in an update. A change of
  Increase Contrast with the page open left the veil of the list in the old state. The viewport now reads the
  two accessibility values, so the list updates. Captures after live changes: `cap/sheet-budget.png`.
- `NativeRecordAuthorRow` added an empty row to the summary section of a record in a shared book, to hold a
  load task. With the veil, that row took the last place of the section and the summary lost its lower edge.
  The load is now the modifier `NativeRecordAuthorLoad` on the summary row. Found by the independent review.

Independent review: a static review of the patch found no blocker and the one defect above.

Limits of this slice:

- No capture shows a record of a shared book; the example book is private. The correction of the author row
  is checked by compilation and review only.
- On the budget page the light does not get shorter when the list scrolls: the scroll view is in the UIKit
  host, outside the reach of the page backdrop. The other three pages have this behavior.
- `NativeTransactionRow` and `NativeTransactionAttachments` also show in the Transactions root and in the
  record form. Their captions use `Lumen.secondaryInk` there too.
- Other pushed pages that these pages open (the days of a budget period, an account list outside Capital)
  keep the system surface until their slice.
- **Task 1.4 stays open.** The four pages and their sections have no `.secondary` style left. Other screens
  keep it until their slice.

## Slice 4: Analytics reports and Overview details (2026-11-25)

Simulator: `Veyrandi surface-4`, iPhone 17, iOS 27.0, a dedicated device, for the captures and the test lanes.
Revision: the work tree of branch `claude/mystifying-lalande-2c7ffe` on `main` at `8fd93ea5`. Logs and
captures are in the ignored folder `.local-output/surface4/` of the work tree.

### Pages

| Page | View | Change |
| --- | --- | --- |
| Cash flow report | `NativeAnalyticsCashFlowPage` | `lumenPage()`, each section on the veil with `lumenListRows()`; the chart keeps its own card |
| Categories report | `NativeAnalyticsCategoriesPage` | The same |
| Week over week | `NativeAnalyticsComparisonPage` | The same |
| Places, list and states | `NativePlacesPage`, `NativePlacesList` | The same for the list, the loading state, and the failure state. The map fills the page and has no light behind it |
| Not on the map | `NativePlacesNotOnMapPage` | The same |
| Purchase patterns | `NativePurchasePatternsPage` | The sections are on the veil. The Analytics route applies `lumenPage()`, because a sheet also shows this page |
| Record lists of Overview and Analytics | `NativeOverviewSourceRecords` | Each row states its place with `lumenListRow`, so the list stays lazy. The two routes apply `lumenPage()`, because a sheet also shows this list |
| Cash flow of Overview | `NativeOverviewCashFlowDetail`, `NativeOverviewCashFlowList` | `lumenPage()`; the totals are on a card or on the veil |
| Days, Week | `NativeOverviewDaysList` | `lumenPage()` and `lumenListRows()` |
| Categories, Top spending | `OverviewRouteView.categories` | `lumenPage()`; the breakdown is on one card |
| Upcoming | `NativeOverviewUpcomingList` | `lumenPage()` and `lumenListRows()` |
| Assets, Liabilities | `NativeOverviewPositions` | The same |
| Net worth | `NativeOverviewCapitalHistory`, `NativeNetWorthSnapshotsSection` | The same. The Snapshots section states the place of each row and keeps its identifier for Show as list |
| Snapshot | `NativeNetWorthSnapshotDetail` | `lumenPage()` and `lumenListRows()` |
| Trips and events, a trip | `NativeOverviewTripsList`, `NativeOverviewTripDetail` and its sections | The same |
| Work equivalent | `NativeOverviewWorkInsightDetail` | The same |
| Unavailable values, an empty block, a page that is gone | `NativeOverviewUnavailableValues`, `NativeOverviewEmptyOwner`, `NativeOverviewRouteUnavailable` | The same |

On these pages and in the sections that they show, each header, footer, plain value of a labeled row, and
caption uses `Lumen.secondaryInk`. The track of the settled part of a trip uses `Lumen.track`. No text, action,
identifier, navigation value, or financial value changes. The page identifier is applied before `lumenPage()`,
so a UI test finds the content of the page as a descendant of the identified element.

`NativeLifeMoneyRow` is a shared row. Its value now uses `Lumen.secondaryInk` on each page that shows it (the
trip page and the Life pages and sheets).

### 4.1 and 4.2

| Task | Check | Exit code | Result |
| --- | --- | --- | --- |
| 4.1 | `./tools/lint.sh` | 0 | No finding |
| 4.1 | `./tools/analyze.sh --changed-since HEAD`, before the commit | 0 | 20 changed files in 4 groups, no finding |
| 4.2 | `axe screenshot` of each page after `axe settings set`: `cap/<page>-light.png`, `-dark.png`, `-reduce-transparency.png`, `-increase-contrast.png`, `-increase-contrast-dark.png`; contact sheets `cap/sheet-<page>.png` | 0 | 27 pages and states, 135 captures, each sheet inspected. Each page shows the neutral light and one veil for each section in light and dark appearance. Reduce Transparency gives opaque sections. Increase Contrast gives a weaker light and outlined opaque sections |
| 4.2 | Selected day of Over time: `cap/sheet-analytics-cash-flow-selected-day.png` | 0 | The name of the day and the bar of the day are in the tint in each of the five states; the other bars are dimmed |
| 4.2 | Selected strip segment: `cap/sheet-analytics-categories-selected-segment.png` | 0 | The selected segment keeps its full color with its mark and its row; the other segments are dimmed. Increase Contrast adds an outline to the segment |

Captured pages: Week over week and the records of one category; Cash flow report (top, selected day, period
rows); Categories report (top, selected segment, By account); Places (map, list, Not on the map); Purchase
patterns; Trips and events; a trip (top and lower part); Work equivalent; Upcoming; Assets; Liabilities; Net
worth (top and Snapshots); a snapshot; Daily expense; Week; Top spending; the records of a category with its
title chip; Cash flow of Overview in Flow mode.

### UI tests of the pages

No contrast UI test of these pages runs the system contrast audit, so no test moved to
`assertVeilTextContrast`. `NativePlacesTests` runs the audit for the other audit types only.

| Run | Command | Exit code | Result |
| --- | --- | --- | --- |
| First revision | `./tools/test-ios.sh ui` for `NativeAnalyticsRootTests`, `NativeReportTests`, `NativePlacesTests`, `NativeChartTests`, `NativeOverviewRouteTests` | 1 | 22 of 23 passed. `NativePlacesTests/testDeniedAccessShowsTheOffLineAndKeepsSearchAndSavedPlaces()` failed one time ("Central Market" not found in the list); it passed alone (exit code 0) and in the run of the final revision |
| Revision after the review | `./tools/test-ios.sh ui` for `NativeOverviewTests`, `NativeOverviewRecoveryTests`, `NativeTypedRouteTests`, `NativeCardSystemTests`, `NativeAnalyticsInsightMarkTests` | 1 | 35 of 39 passed. Four tests of `NativeOverviewTests` failed; see below |
| Baseline, `main` at `9b6b5e1c` in a detached work tree | `./tools/test-ios.sh ui` for the four failed tests | 1 | Three fail in the same way on `main`. `testOverviewChartModeAndCustomizationSurviveRelaunch()` passes on `main` |
| Final revision | `./tools/test-ios.sh ui` for the five classes of the first run and `NativeOverviewTests/testOverviewChartModeAndCustomizationSurviveRelaunch()` | 0 | 24 of 24 passed |
| Final revision | `./tools/test-ios.sh ui` for `NativePurchaseSheetTests`, `NativeTripLiveActivityTests`, `NativeHiddenBookTests`, `NativeSectionSheetTests`, `NativeAskFromCardsTests` | 0 | 19 of 19 passed |
| Final revision | `./tools/test-ios.sh ui` for `NativeTypedRouteTests`, `NativeOverviewRecoveryTests`, `NativeCardSystemTests`, `NativeAnalyticsInsightMarkTests` | 1 | 13 of 15 passed, while the analysis of the merged tree ran at the same time. `NativeCardSystemTests/testHiddenModeKeepsTheSentencesWithoutAmounts()` ("The switch must read 1 after the tap") and `NativeTypedRouteTests/testCategoryRecordsPageKeepsItsRecordsAfterForegroundReturn()` ("The app must enter the background.") failed; both passed in the run before the review, and both passed alone on the merged tree (exit code 0, 2 of 2) |
| Merged tree (`main` at `9b6b5e1c` merged into the branch) | `./tools/analyze.sh --changed-since refs/heads/main` | 0 | No finding in a changed file |
| Merged tree | `./tools/lint.sh` | 0 | No finding |
| Merged tree | `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | The change is valid |
| Merged tree | `npm run spec:check` | 0 | 61 items and 284 archived items, no blocking issue |

Correction from the tests: `testOverviewChartModeAndCustomizationSurviveRelaunch()` failed with "No matches
found for Descendants matching type SegmentedControl". The identifier `native.overview.cashFlow.report` was
after `lumenPage()`, which adds a background to the page, and the test did not find the chart mode control as
a descendant of the identified element. The identifier is now before `lumenPage()` on each page of this slice.

Known failures outside this slice, the same on `main` at `9b6b5e1c` on the same Simulator:
`NativeOverviewTests/testLargestWorkInputDonePreservesAcceptedInputsAndHours()`,
`testTripCreationEditingAndAcceptedLinksSurviveRelaunch()`, and
`testWorkInsightEditedInputsAndCalculatedHoursSurviveRelaunch()` fail with "The same complete Overview input
must stay above its keyboard with its original raw value." in the editor sheets, which this slice does not
change.

### Independent review

One static review of the patch found one defect and one risk; both are corrected.

- `NativeOverviewSourceRecords` had `lumenPage()` in the page, and the purchase check sheet also pushes this
  list, so a sheet showed the light. The two routes now apply `lumenPage()`.
- `lumenListRows()` builds each section again, so the identifier of the Snapshots section could stop as the
  target of Show as list. The section is now outside `lumenListRows()` and states the place of each row. Check
  on the Simulator: Show as list moves the page to the Snapshots rows (`show-as-list.png`).

### Limits of this slice

- No capture shows these pages: the Cash flow list of Overview (`NativeOverviewCashFlowList`), Unavailable
  values, an empty block, a page that is gone, the loading and failure states of a report, and the record lists
  of a period, a flow, and a place. They use the same modifiers as the captured pages; compilation and review
  are their only checks. No capture shows the iPad.
- Ask AI, an analysis run, and the month story are pages of the Analytics stack but not reports; they keep the
  system surface until slice 5. `NativeWaitTiersPage` (a form that Purchase patterns opens) keeps it too.
- A record list that a page opens with a link of its own (Purchase patterns, a challenge, commitments, the
  month story) has veil rows and no light, because the list gets the light at a route only.
- The purchase check sheet shows Purchase patterns with veil rows on the system list background. Slice 5.2
  owns the sheets.
- The value of a `Picker` with the navigation link style (Travel currency) and the placeholder of a text field
  keep system styles; SwiftUI gives no style for them here.
- The date on the trip cover is dark on the deep cover in light appearance
  (`cap/sheet-overview-trip.png`). This slice does not change the cover; the state on `main` was not compared.
- The first run of `NativeOverviewTests` (10 passed tests) was before the identifier correction; only its
  chart mode test ran again on the final revision.
- **Task 1.4 stays open.** These pages and their sections have no `.secondary` text style left, except the
  system styles above. Other screens keep it until their slice.


## Slice 5: other pages, sheets, and the Settings cover (2026-11-26)

Simulators: `Veyrandi surface-5` for the test lanes and `Veyrandi surface-5 capture` for the captures; both
iPhone 17, iOS 27.0, dedicated devices, deleted at the end. Revision: the work tree of branch
`claude/intelligent-noyce-be1eb7` on `main` at `7753dfd3`. Logs and captures are in the ignored folder
`.local-output/surface5/` of the work tree.

### Design system

| Change | Where | Reason |
| --- | --- | --- |
| `lumenPage()` finds the presentation of its view controller. In a sheet it draws no page color and no light, and its loop does not run | `LumenLight.swift` (`LumenCoverProbe`) | 43 views show as a pushed page and also in a sheet (the Purchases pages, the AI settings pages, the Preferences pages). One modifier is now correct in the two places, and a link in such a view needs no second modifier |
| The probe gives no accessibility identifier, and the backdrop is hidden from accessibility | `LumenLight.swift` | An identifier after `lumenPage()` went to the probe view, and a UI test found the probe as the identified element. The lesson of slice 4 (identifier before `lumenPage()`) is no longer necessary |
| `LumenForm` and `LumenList`: a form or a list with its sections on the veil and `lumenPage()` | `LumenListSurface.swift` | One word replaces four lines in each form and list. With the wrapper lines, 46 SwiftLint length findings came up; with the containers, none |
| `lumenListRows()` gives a section header and a section footer the secondary ink | `LumenListSurface.swift` | The system header and footer style is the system secondary label |

### 5.1 Pushed pages and the Settings cover

231 forms and lists use `LumenForm` or `LumenList`. The route pages that moved: Ask AI, an analysis run and the
run list, the month story, the calendar, Trash, an account list outside Capital, the cash budget page, the days
of a budget period, Subscription costs, Purchase decisions, the subscription pages, the debt, investment, and
other-asset pages, Portfolio review, the Life pages, the Plans pages, and each page that these pages open
(`NativeWaitTiersPage`, a challenge, commitments). The Settings cover and each page that it opens show the
neutral light. The month story cover and the debt story cover use `lumenCard`. A license text and a diagnostics
report are on the open page.

`NativeOverviewSourceRecords` and `NativePurchasePatternsPage` now apply the page surface themselves, so a record
list that a page opens with a link of its own has the light, and the purchase check sheet shows Purchase
patterns with no light and no system list background. The two limits of slice 4 on these lists are closed.

A scroll target that was on a whole section is lost when `lumenListRows()` builds the section again. The first
correction moved five ids to a row. That was not sufficient for Ask AI: two rows of one turn got the same id,
and the list did not scroll the new turn to the top, so the Review action stayed under the composer (found on
the merged tree, see "Merged tree" below). The design system now keeps the target: `lumenSectionID(_:)` states
the id of a section, and `lumenListRows()` gives it to the section that it builds. The turn of Ask AI and the
feedback section of the three investment forms use it; the day header of the planned calendar keeps its id on
the header. The rebuild also gives each row a key that stays unique when two rows have one id, and a row with
`lumenOpenRows()` has no place in the veil, so the row after an open row gets the top corners of the veil (the
answer of a turn after its question).

### 5.2 Sheets, forms, and docked actions

Each sheet form and list has veil sections and no light. The Add sheet has no opaque background: the SwiftUI
background and the background of its UIKit host are removed.

24 docked strips had `.background(.background)`. Each strip has no background now, its host uses
`safeAreaBar(edge: .bottom)`, and its primary action uses the system glass style (`.glassProminent`): the debt,
debt repayment, debt review, investment (holding, action, asset details, opening, reversal, trade), other asset,
portfolio targets, category and template, rule, record entry, setup (two steps), budget, cash budget (five
forms), goal, goal assignment, subscription, and subscription tracking forms. The Review action of the category
editor and of the rule editor was an action capsule; it is now the one glass action with the ink and the weight
of the other docked actions. No sheet has a second glass element (static review of each sheet with a glass
button; the undo banner of the occurrence sheet is the one glass element of that sheet).

### 5.3 Whole-screen states

| State | Where | Now |
| --- | --- | --- |
| No records in a month, no matching records, no records on a day, no drafts, no planned payments, an invalid filter | Transactions root | On the open page, outside the veil. The drafts block keeps its veil |
| The records could not be opened, and the startup progress | App shell | Fills the screen on the page color with the neutral light |
| Loading, unavailable, invalid records | Subscription costs, the days of a budget period | One backdrop for each state; the message is on the open page |
| A single message in place of the content ("Unavailable", "The report could not be calculated…", "Analysis could not be opened.", "This record is no longer available.", "No matching records") | 14 pages | `lumenOpenRows()` on the message |
| The load failure with Retry of Life tools and of Plans, "AI settings could not be opened." | 3 pages | `lumenOpenRows()` on the message and on Retry |

### `.secondary`

Each `.foregroundStyle(.secondary)`, `Color.secondary` text color, `AnyShapeStyle(.secondary)` text style, and
attributed `.secondary` text color in `Sources/VeyrandiUI` uses `Lumen.secondaryInk` (203 places). 184 plain
text values of a labeled row got the ink. Search after the change:
`grep -rnE "\.secondary\b" Sources/VeyrandiUI` gives four lines, none of them a text style: the border of the
Ask AI scope capsule (`AskAIPageParts.swift:17`), and three fills (`.background.secondary`, `.fill.secondary`).

**Task 1.4 stays open.** No explicit `.secondary` text style is left, but the system still draws its own
secondary label in these places: a labeled row whose value is not one plain text (205 rows: text fields,
pickers, and values in a condition), the value of a menu picker, a text field placeholder, and two labeled
values that keep the system style because the ink puts their file over a SwiftLint length limit
(`NativeWaitDecisionSheet.swift`, the price; `NativeCaptureImageInput.swift`, the crop amount). The known issue
of `LumenAuroraContrastTests` (the system secondary label is below 4.5:1 in light appearance) is still true for
these places, so the test keeps it.

### Captures

`axe screenshot` after `axe settings set`, five states for each screen (light, dark, Reduce Transparency,
Increase Contrast, Increase Contrast in dark appearance), with one contact sheet for each screen
(`cap/sheet-<screen>.png`). Each contact sheet was inspected.

| Screen | Result |
| --- | --- |
| Settings cover (`settings`), Categories and tags (`settings-categories`), About (`settings-about`) | The neutral light, one veil for each section. Reduce Transparency gives opaque sections; Increase Contrast gives a weaker light and outlined sections. The reorder handles of the category list show in edit mode |
| Ask AI (`ask-ai`) | The light and veil sections. The composer keeps the system bar material (group 6) |
| Subscription costs (`subscription-costs`), the subscription list (`subscriptions-list`), a debt (`debt-detail`) | The light; the totals of Subscription costs are on the open page |
| Add sheet (`sheet-add`), record form (`sheet-entry`, `entry-focused.png`) | No light, the system sheet background, veil sections, one glass Save. With the keyboard open, the content under the Done and Save actions is blurred by the system edge effect of the bar |
| Empty Transactions root (`empty-transactions`) | "No records in Jun 2026" is on the open page; the drafts block keeps its veil |
| Overview with no records in the month (`empty-overview-blocks`) | "No records this week" and "No spending yet" are inside the veil of their blocks |

### Contrast UI tests on the veil

Under the owner rule of 2026-11-25, two flat-color readings moved to the veil reading
(`NativeExactValuePixels.veilContrast`, the lowest `ShellPixelContrast.inkRatio` of the text lines of one crop,
floor 4.5:1): the failure text of the record form (`NativeCatalogTestSupport.swift`; the flat reader gave
1.12:1, the difference of two veil colors) and the read-only analysis text of Ask AI
(`NativeAnalysisContrastTests.swift`; the flat reader found no flat glyph core). The private flat reader of the
analysis test is removed. No test runs the system contrast audit on a page of this slice.

### Checks

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` (final revision) | 0 | No finding |
| `./tools/build.sh` (two runs, before the containers) | 0 | The Simulator build passed; `safeAreaBar` and `.glassProminent` compile for iOS 26.0 |
| `./tools/analyze.sh --changed-since refs/heads/main` (final revision, third run) | 0 | 255 changed files in 4 groups, no finding. The first two runs had exit code 1; see below |
| `swift build` (host, final revision) | 0 | Build complete |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | The change is valid |
| `npm run spec:check` | 0 | 61 items and 284 archived items, no blocking issue |

UI test runs (`./tools/test-ios.sh ui`, each in the build slot with its 45-minute limit):

| Run | Classes or tests | Exit code | Result |
| --- | --- | --- | --- |
| 1, first revision | `NativeEntryTests`, `NativeBudgetInputTests`, `NativeCatalogTests` and five more classes | 137 | Stopped by the limit: 37 passed, 7 failed. Two budget input tests did not find text under the form identifier (the probe had the identifier); two Ask AI proposal tests did not find the Apply action (a lost scroll target, and the change preview list); three record form tests read 1.12:1 with the flat-color reader |
| 2, after the corrections | The 7 failed tests | 1 | 6 of 7 passed. The tag proposal test failed again (the scroll target of the turn) |
| 3 | The tag proposal test, `NativeInvestmentMetadataTests`, `NativePlannedCalendarTests`, `NativeGoalTests`, `NativeSettingsScopeTests`, `NativeSetupTests`, `NativeCurrencyTests`, `NativeDebtTests`, `NativeCapitalAccessibilityTests`, `NativeSettingsGapsTests`, `ShellEmptyStateTests`, `ShellSheetTests`, `NativeAnalysisContrastTests` | 137 | Stopped by the limit: 30 passed, 1 failed (the Russian analysis contrast test with the flat-color reader) |
| 4 | `NativeBudgetInputTests`, `NativePlanningContrastTests`, `NativePurchaseSheetTests`, `NativeTransactionsTests`, `NativeAnalysisContrastTests` | 137 | Stopped by the limit: 21 passed, 2 failed. The two analysis contrast tests failed in the setup step ("The complete setup control must be visible and hittable"), while captures ran on the second Simulator; both passed in run 5 with no other load |
| 5, final revision of the screens | `NativeAnalysisContrastTests`, `NativeCatalogTests`, `NativeWaitCommitmentTests`, `NativeTransactionsTests`, `ShellSheetTests` | 0 | 18 of 18 passed |
| 6 | `NativeOverviewTests/testCustomizationMenuAndNativeDragPersistOrder`, `NativePayeeRuleTests`, `NativeTemplateTests` | 0 | 12 of 12 passed; the drag to reorder keeps its order in a rebuilt section |

The open rows of the single messages came after run 4. Runs 5 and 6 were built with the first 14, and run 6 with
the last three; no test opens one of these states.

The first two runs of the analysis lane had exit code 1 in the host build: `HeroFigure.swift`,
`SummarySentence.swift`, `NativeCaptureSummaryText.swift`, and `ThinkingOrbGallery.swift` also compile for the
host, where `Lumen` does not exist. They now use the color asset of the secondary ink (`ShellSecondaryLabel`)
directly, as the other cross-platform files do. The UI test runs were before this correction; it changes no
color value.

### Merged tree

`main` moved from `7753dfd3` to `404996f7` during the slice (UI test files of other sessions only; no file of
this slice). After the merge of `refs/heads/main` into the branch:

| Run | Tests | Exit code | Result |
| --- | --- | --- | --- |
| 7, merged tree | `ShellEmptyStateTests`, the two Ask AI proposal tests, `NativeLifeToolsTests`, `NativePlansTests` | 1 | 11 passed, 2 failed: the tag proposal test (the Apply action did not show) and `ShellEmptyStateTests/testEnglishNoMatchingRecordsIsFullyRendered` ("The real foreground root canvas must reach the requested appearance.") |
| Baseline, `main` at `404996f7` in a detached work tree | The two failed tests | 0 | 2 of 2 passed, so the two failures came from this slice |
| 8, after the corrections | The two Ask AI proposal tests, `ShellEmptyStateTests`, `NativePlannedCalendarTests`, `NativeInvestmentMetadataTests` | 0 | 12 of 12 passed |
| After the corrections | `./tools/analyze.sh --changed-since HEAD` for the 7 files of the corrections | 0 | No finding |
| After the corrections | `./tools/lint.sh` | 0 | No finding |

Cause and correction of the first failure: the scroll target of the turn, above.

Cause of the second failure, with the measured values: `waitForShellCanvas` is a check of the appearance before
a text reading; it wants a median canvas value above 230 in light appearance and below 50 in dark appearance.
The empty state of the Transactions root is now on the open page and not on a veil card, and the canvas of
`native.transactions.results` gave a median of 230 in light appearance (32 to 34 in dark appearance), one
unit below the limit. On `main`, the Planning root gives 231 to 232 in the same check. The floor for light
appearance is now 200, the same value and the same reason as `completeLightText` in slice 3 (the neutral light
is behind the content; a dark canvas is below 50). It is not a contrast floor. **This is a changed test value.
The owner confirmed the floor of 200 on 2026-11-26.**

### Independent reviews

One static review for each task; no blocker.

- 5.1: the review asked for runtime proof of reorder and delete (the rebuild of a section), of the scroll
  targets, and of the tint of a control in a header or a footer. Proof: `NativeOverviewCustomizationTests`
  (drag to reorder), `NativeBudgetInputTests` and `NativeEntryTests` (scroll to the focused field),
  `NativePlannedCalendarTests`, and the Ask AI proposal test after the id correction above. Not proved: the
  tint of the three controls in a header or a footer (see the limits).
- 5.2: one defect, corrected: the UIKit host of the Add sheet kept an opaque background. Two risks are in the
  limits (text in a docked strip, the disabled Review action).
- 5.3: one defect and one risk, corrected: the invalid-filter message of the Transactions root and the two
  messages of the budget days list were on a veil.

### Limits of this slice

- A docked strip can show text or a Done capsule next to the glass action: the feedback of the three investment
  forms, the template hint, the reason of the setup steps, the failure text of the two subscription forms, and
  the Done capsule of the record, goal, budget, and investment forms. The strip has no surface; the system edge
  effect of `safeAreaBar` is behind it. One capture shows Done and Save above the keyboard
  (`cap/entry-focused.png`); the contrast of the other texts over scrolled content is not measured. With
  Increase Contrast the Done capsule has a border and no fill.
- These docked actions had no opaque background and keep the bordered style: the space name sheet, the two
  budget cover forms, the two investment price forms, the found-subscription review, and the Ask by voice dock.
  The footer of the AI change preview keeps the bar material (group 6).
- The disabled Review action of the category editor and of the rule editor has no capture.
- "AI history Trash" (a link in a footer) and "Record again" (a button in a header, two views) are in a header
  or a footer that now has the secondary ink. No capture shows that they keep the tint.
- A progress row of a loading page is still a row on a veil. "Local spaces could not be opened." shows with
  other rows and keeps its veil. The Overview failure and the missing-currency state are in a scroll view and
  were not checked. The messages that moved to the open page in the last correction (Life tools, Plans, AI
  settings, and the 14 pages) have no capture, and no UI test opens them; the analysis lane compiles them.
- `lumenListRows()` builds each row of a section on each update. The time zone list, the currency list, and the
  AI history are long lists in `LumenList`; their speed is not measured.
- In a sheet, `lumenPage()` draws the page color for the first frame, before the probe reports. No capture shows
  the first frame.
- No capture shows: an analysis run, the month story, the calendar, the Life pages, the Plans pages, the
  purchase check sheet, a goal or budget form, the startup error, and the iPad. They use the same containers as
  the captured screens. The captures of Settings, Ask AI, and the subscription pages are from the build before
  the last three corrections, which do not touch those pages.
- The UI test classes were selected; 137 classes exist and the complete lane was not run.

## Slice 6: edge bars (2026-11-26)

Revision: branch `claude/keen-fermi-cc69a9`, three code commits on `feaf685f` (the bars, the banner corrections, the composer correction). Dedicated Simulator: iPhone 17,
iOS 27.0 (24A434), created for this slice and deleted after it. All data in the captures is synthetic.

### The four bars

| Bar | File | Before | Now |
| --- | --- | --- | --- |
| Ask AI composer | `Sources/VeyrandiUI/Destinations/AskAIPage.swift` | `.background(.bar)` at the full width; the text field had a fill | One `lumenFloating(.block)` element with a 16 pt side inset and an 8 pt bottom inset; the field has no fill of its own |
| Footer of the AI change preview | `Sources/VeyrandiUI/Analysis/NativeChangePreviewSheet.swift` | Cancel and Apply (or Done) on `.background(.bar)` | The docked glass action of the sheet (`safeAreaBar`, `.glassProminent`), as design.md gives for a sheet and as slice 5 built it. Cancel is the cancellation action of the toolbar, so the sheet has one glass element of its own |
| Space access banner | `Sources/VeyrandiUI/Sync/NativeSharingPresentation.swift` (`NativeSpaceAccessBanner`) | `.background(.bar)` at the full width | `lumenFloating(.block)` with the same insets |
| Sync banner | `Sources/VeyrandiUI/Sync/NativeSharingPresentation.swift` (`NativeSyncRootBanner`) | `.background(.bar)` at the full width | `lumenFloating(.block)` with the same insets |

`NativeRootAccessBanner` puts the two sharing banners in one `LumenFloatingGroup`. No file of the period row or
of the root chrome changed; `RootChrome.swift` still hosts `NativeRootAccessBanner` at line 93. No
`.background(.bar)` is left in `Sources` (`grep -rn "\.background(\.bar)" Sources`: no line), and the three
`swiftlint:disable:next native_surface_material` comments of the bars are removed.

### Corrections found by the captures and the review

- The undo banner of a record is in the bottom inset of `DestinationStack`, outside the navigation stack. A
  bottom inset inside the stack does not move above it. Measured on a root with both banners before the
  correction: the access banner at y 741 to 783 and the undo banner at y 731 to 783, so the undo banner covered
  the access banner and its OK action. The old bar had the same structure. The sharing banners and the composer
  now add `nativeRecordUndoBannerHeight` to their bottom inset. Measured after the correction: the access banner
  at y 681 to 723, the undo banner from y 731.
- At an accessibility text size the sync banner kept its message next to Details, and words broke in the middle.
  The banner now puts Details under the message and hides the symbol at these sizes.

### Text, actions, and identifiers

- The list of each `accessibilityIdentifier`, `accessibilityLabel`, and `Text.shell` literal of the three files
  is the same on `refs/heads/main` and on the branch (76 literals, `diff` exit code 0).
- The accessibility tree of the Simulator shows `native.analysis.preview.cancel` ("Cancel"),
  `native.analysis.preview.apply` ("Apply 1 change"), `native.analysis.preview.done`, `native.analysis.composer`,
  `native.analysis.send`, `native.access.banner`, `native.access.acknowledge`, and the sync banner with Details.
- The conditions of Cancel (`results == nil`, disabled while applying), Apply (disabled while applying or with
  no included change), and Done did not change. Cancel changed its position, from the footer to the toolbar.

### Captures

`axe screenshot` after `axe settings set`. Folder: `edge-bars-captures/` in the shared notes folder of the
session group (the `.local-output` folder of the work tree was deleted by another process during the slice).
One contact sheet for each bar has six states: light, dark, Reduce Transparency, Increase Contrast, Increase
Contrast in dark appearance, and the largest accessibility text size. Each sheet was inspected.

| Capture | Result |
| --- | --- |
| `sheet-composer.png`, `cap/composer-keyboard-light.png`, `cap/composer-keyboard-dark.png`, `cap/composer-scrolled-end.png` | One glass element above the tab bar, and above the keyboard with two lines of text. The last turn of the conversation stops above the composer. Reduce Transparency gives an opaque element; Increase Contrast gives an outline |
| `sheet-footer.png`, `cap/footer-done-light.png` | One docked glass action; Cancel in the toolbar; Done after Apply. At the largest text size the action has two lines |
| `sheet-banners.png` | The access banner (with OK) above the sync banner, two glass forms in one container with an 8 pt gap, above the tab bar. At the largest text size Details is under the message |
| `cap/access-with-undo-light.png`, `cap/access-with-undo-dark.png` | The access banner above the undo banner, no overlap |
| `cap/composer-with-undo-light.png` | The composer above the undo banner on Ask AI: the composer at y 679 to 719, the undo banner from y 731 |
| `cap/root-no-banner-light.png` | A root with no banner has no added inset |

No bar has a glow or a light of its own.

### Checks

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` (final code) | 0 | No finding. The first run gave two findings in the composer (a spacing value of 6 and a file of 401 lines); both corrected |
| `./tools/build.sh` (three runs, with the capture patch) | 0 | The Simulator build passed |
| `./tools/analyze.sh --changed-since refs/heads/main` (final code) | 0 | "Unsigned test build and Swift semantic analysis passed" |
| `./tools/test-ios.sh ui VeyrandiUITests/NativeSharedAccessTests VeyrandiUITests/NativeAnalysisAmbiguousAccountTests VeyrandiUITests/NativeAnalysisContrastTests` and eleven Ask AI methods of `VeyrandiUITests/NativeEntryTests` (final code) | 0 | 17 of 17 tests passed. The methods: the two Ask by voice tests, the three proposal tests, the five conversation tests, and `testModelDetailAndCreditFailureOfferARouteChoiceOnAskAI` |
| The same UI command, first try | 2 | A shell quoting error of the session; the script refused the filters and no test ran |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | Valid |
| `npm run spec:check` | 0 | Passed |

After the merge of `refs/heads/main` into the branch (main changed other parts of
`NativeSharingPresentation.swift`; the merge had no conflict):

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/lint.sh` | 2 | One finding, not of this slice: `Sources/VeyrandiUI/AI/NativeAISettings.swift` has 401 lines (`file_length`). The file is the same on `refs/heads/main`. No finding in the files of the slice |
| `./tools/analyze.sh --changed-since HEAD^2` | 0 | Passed |
| `./tools/test-ios.sh ui VeyrandiUITests/NativeSharedAccessTests VeyrandiUITests/NativeEntryTests/testATagProposalAppliesOnlyAfterApply VeyrandiUITests/NativeEntryTests/testQuestionShowsACheckedAnswerEvidenceAndADurableHistory` | 0 | 5 of 5 tests passed |

No test value and no test file changed.

### Independent review

One static review by the `reviewer` agent of the patch before the composer correction, with the acceptance
criteria and the check results. No blocker. One major finding, confirmed and corrected: the composer did not
move above the undo banner (see the corrections). Two minor findings, not changed: the tap area of the
composer field (in the limits) and the 8 pt gap of the two sharing banners at the container spacing (the
capture shows two separate forms). The review found the conditions of Cancel, Apply, and Done, the height
measurement of `NativeRootAccessBanner`, the identifiers, and the project rules correct.

### Limits of this slice

- No test hook and no CloudKit account can show the sync banner on the Simulator. Its captures come from a
  temporary local patch that forced the banner `offline(waiting: 3)` and created the sync session for the test
  store. The patch was removed before the commit and is not in the branch. The Details sheet of the banner was
  not opened.
- The undo banner and the sharing banners (and the composer) are in two different bottom insets, so they are
  not in one glass container; they are two glass elements with an 8 pt gap. One container needs the banner
  host of `RootChrome.swift` or of `DestinationStack.swift` to move, and the root chrome belongs to the change
  `replace-root-period-stepper-with-period-row`. `TransactionsPanesView` (iPad record panes) does not set
  `nativeRecordUndoBannerHeight`, so there the overlap of the undo banner and a sharing banner is not corrected.
  The budget undo banner of the Planning root is above the sharing banners in the same stack of insets and was
  not captured with them.
- Cancel of the change preview moved from the footer to the toolbar. This follows design.md ("the bar is the
  docked primary action"); it is a change of position that the owner can reverse.
- At the largest text size the two sharing banners cover about half of the screen, and the access banner keeps
  OK beside its message. Text of the page shows through the glass of a bar while content scrolls under it; no
  contrast value was measured for text on a bar over scrolled content.
- Only the line of text of the composer field takes focus on a tap; the padding around it does not. The old
  field had the same limit.
- The disabled Apply action (no included change) and the composer while a request runs have no capture. The
  rendering cost of glass on the bars (design.md, risks) was not measured. No iPad capture.

## Slice 7: iPad (2026-11-27)

Revision: branch `claude/magical-hofstadter-ddf13a`, two code commits on `1a41decfc` (`28cf7b54f` the light,
`ce4a175ef` the undo banner). Dedicated Simulators, created for this slice and deleted after it: iPad Pro
11-inch (M5), iOS 27.0 (24A434), and iPhone 17, iOS 27.0, for the iPhone comparison. All data in the captures
is synthetic (the example book, and a test store with one synthetic account and record).

### Before the change

Captured with an app built from `1a41decfc`. On the record panes of Transactions (`TransactionsPanesView`):

- The list column and the detail pane each drew their own light (`LumenPageBackdrop` of the root and of the
  record page), so the light broke at the column divider.
- A white band (y 0 to 96 pt in portrait) was under the tab bar, above the split view.
- With no selection, the detail pane was white.
- The undo banner covered the access banner and its OK: the access banner at y 1140 to 1182 (x 16 to 304), the
  Undo and Close buttons of the undo banner at y 1134 to 1178.

### The change

- `LumenPageBackdrop` reads a new environment value, `lumenLightBehind`. When it is set, the page draws no light
  and no page color, and it clears the `.navigation` and `.navigationSplitView` container backgrounds.
- `lumenSplitPage()` draws one neutral light behind the whole split view and sets `lumenLightBehind` for its
  columns. `TransactionsPanesView` uses it, and puts `lumenPage()` on the root of the pane, so the empty pane
  is on the light.
- Separate commit: `TransactionsPanesView` measures the undo banner and sets `nativeRecordUndoBannerHeight`, as
  `DestinationStack` does. No file of the root chrome or of the period row changed.

### Captures

`axe screenshot` after `axe settings set`; landscape through the Simulator control. Folder: `ipad-light/cap/`
in the shared notes folder of the session group; captures before the change are in `ipad-light/base/`. Each
capture was inspected.

| Capture | Result |
| --- | --- |
| `sheet-appearance.png` (portrait record panes: light, dark, Reduce Transparency, Increase Contrast, Increase Contrast in dark appearance) | One light from the top of the window through both columns. No white band. The content of both columns is on the veil |
| `pad-portrait-light-emptypane.png`, `pad-portrait-light-banners.png` | The empty pane is on the same light. The access banner at y 1080 to 1122, the undo banner from y 1130: no overlap |
| `sheet-landscape.png` | Landscape with the navigation sidebar shown and hidden. The sidebar is system glass and its rows have no veil |
| `pad-landscape-reducemotion-*.png` | With Reduce Motion, two frames 3 s apart are the same (the loop does not run). Sidebar shown and hidden: the light has the same color at the same window points, so it does not jump |
| `rm-scroll-0.png`, `rm-scroll-1.png` | With Reduce Motion, the list scrolled: the light behind the pane does not change (2 levels or less) |
| `sheet-narrow.png` | A narrow window (Windowed Apps, compact width) shows the iPhone surfaces: the tab bar, the list on the veil, one light |
| `sheet-phone-before-after.png` | iPhone 17, the Transactions root and the record page before and after: the same layout and surfaces |
| `sheet-trash-compare.png`, `base/sheet-trash-pad-base.png` | The Move to Trash sheet, opened from the pane, before and after: the same sheet color (248, 248, 247) |

### Open item: the glass of the list column

`NavigationSplitView` on iOS 27 puts a system glass panel behind the list column. LLDB on the running app shows
a `_UIMultiLayer` with a `CASDFLayer` and a `CABackdropLayer` of 320 × 1114 pt in the column view of UIKit, not
in SwiftUI content. `UIKitSplitViewController.primaryBackgroundStyle` is 1 (sidebar); a change at runtime to 0
does not hold, and `.listStyle(.insetGrouped)` on the list column does not remove the panel.

The panel makes a step at the column divider. Measured as the largest difference of one color channel across
the divider, from y 125 to 1200 pt in portrait: 15 in light, 29 in dark, 11 with Reduce Transparency, 13 with
Increase Contrast, 39 with Increase Contrast in dark appearance. With the panel layers hidden at runtime (LLDB,
test only), the step is 3 or less. So the panel is the only edge between the columns. Removing it needs a
replacement of the native split view with a custom two-pane layout, or the owner accepts the system glass of
the list column.

**Owner decision (2026-11-27):** the system glass of the list column stays; the native split view is not
replaced. With this decision each acceptance item of 7.1 is met, and task 7.1 is marked done. The decision is
in DESIGN.md section 9 (iPad) and in the decision log.

### Checks

| Command | Exit code | Result |
| --- | --- | --- |
| `./tools/build.sh` (final code) | 0 | The Simulator build passed |
| `./tools/lint.sh` (before and after the merge of `refs/heads/main`) | 2 | One finding, not of this slice: `Sources/VeyrandiUI/AI/NativeAISettings.swift` has 401 lines (`file_length`); the file is the same on `refs/heads/main` |
| `./tools/analyze.sh --changed-since refs/heads/main` | 0 | "Unsigned test build and Swift semantic analysis passed" (2 files) |
| `./tools/test-ios.sh ipad`, run 1 (before the merge) | 1 | 10 of 16 passed. The 6 failures ran in an app window of 834 × 1210 pt at x 1 in portrait and of 964 × 834 pt in landscape, which the window resize of the narrow-window capture left in SpringBoard ("The launch animation must end before geometry checks"; ""Manual" must lie inside the window … in (124.0, 0.0, 964.0, 834.0)"). The Simulator was erased after this run |
| `./tools/test-ios.sh ipad`, run 2 (merged tree, erased Simulator) | 137 | The 45-minute limit of the build slot stopped the run. 6 cases passed; `ShellAddInkTests/testAddInkInDarkAppearance` and `testAddInkInLightAppearance` failed because the Settings app did not start on the new Simulator ("Failed to activate application 'com.apple.Preferences'") |
| `./tools/test-ios.sh ui` with the 4 cases that had no pass on the merged tree and the 2 Add ink cases (merged tree) | 0 | 6 of 6 passed |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | Valid |
| `npm run spec:check` | 0 | Passed |

Each of the 16 cases of the `ipad` lane passed on this code: 12 on the merged tree, and
`ShellIPadWorkspaceTests` (Trash, Overview columns, readable columns) and `ShellOrientationTests` in run 1. The
merge changed no file of this slice. No test value and no test file changed.

### Independent review

One static review by the `reviewer` agent with the patch, the acceptance criteria, and the check results. No
blocker. Findings:

- The light now takes its top and its scroll from the split view, not from a column page (major, likely). The
  captures above show that the light in the split view does not follow the scroll of a column, so a push or pop
  in the pane cannot move it. The strong part of the light now starts under the tab bar of the window and not
  under the bars of the list column. Not changed: one light for two columns that scroll on their own cannot
  follow both; the owner can decide otherwise.
- `lumenLightBehind` also reaches sheets that open from the panes (minor). The Move to Trash sheet has the same
  color before and after. Not changed.
- DESIGN.md section 10 says that each page has its own light that moves with the page; in the split view a page
  of the pane has no light of its own. For group 8 (documents).

The review found no defect in the loop pause, the Reduce Motion behavior, the mood, the undo banner height, the
empty pane, the iPhone and compact paths, or the project rules.

### Limits of this slice

- The example book has no linked records, so no page was pushed inside the pane. The pages of the pane draw no
  light, and the light of the split view did not change with a scroll; a push in the pane was not captured.
- The transition of the sidebar was not captured frame by frame; only the end states were compared.
- Only one iPad model (11-inch) was used. The 13-inch iPad and Stage Manager were not checked.

## Slice 8: checks and documents (2026-11-27)

Revision: branch `claude/elated-burnell-619403` on `0e16e3f36`; commits `e45dbed25` (lint rule), `4f3a7bf3a`
(four pages), `aa4cb2048` (documents). Logs are in the shared notes folder of the session group,
`surface-final/`. Dedicated Simulator: iPhone 17, iOS 27.0 (24A434), created for this slice and deleted after it.

### 8.1 The lint rule

`native_surface_material` (`.swiftlint.yml`) also finds:

- An opaque surface fill: the `.background` style or a system background color (`systemBackground`,
  `secondarySystemBackground`, the grouped forms) in `.background`, `.fill`, `.listRowBackground`,
  `.presentationBackground`, or `.containerBackground`; `.background()` and `.background(in:)`, which draw the
  default background; a UIKit `backgroundColor` set to a system background color. A translucent
  `.background.opacity(` is not matched.
- The prominent glass button style (`.buttonStyle(.glassProminent)`, `GlassProminentButtonStyle`) outside the
  design system. The one docked action uses the new `lumenPrimaryAction()` of `LumenSurface.swift`. The neutral
  `.glass` style of a control stays allowed (parent decision of 2026-11-27: a control on a page or a bar is glass
  by the layer table of DESIGN section 9).

Exclusions (parent decision of 2026-11-27, each one file): `Sources/VeyrandiUI/Privacy/PrivacyCover.swift` and
`Sources/VeyrandiUI/Privacy/NativeLockView.swift` (opaque, to hide the content), `Widgets/SurfaceChrome.swift`
(the system widget background, DESIGN section 16). `docs/code-quality.md` gives each reason.

Uses that the rule found and that were corrected: 26 docked actions (`.buttonStyle(.glassProminent)` to
`lumenPrimaryAction()`, the same style), two previews (`NativeCapitalTileCharts+Previews.swift` to `lumenCard`,
`NativeEntityMark+Previews.swift` with no background), and the opaque fill of the `.page` variant of
`DifferenceCard` (removed; the app uses `NativeOverviewHero`, whose page variant has no surface).

Mutation proof (one run of `./tools/lint.sh` with three added lines, then the files were restored):

| Added line | Result |
| --- | --- |
| `.background(.background)` in `NativeBackupDeletionPage.swift:63` | Reported: `Native surface material Violation` at line 63 |
| `.buttonStyle(.glassProminent)` in `NativeDebtForm.swift:151` | Reported: `Native surface material Violation` at line 151 |
| `.buttonStyle(.glass)` after a second action style in the same form | Not reported, as decided |

The rule reads one line pattern in one file. It cannot see a second `lumenPrimaryAction()` or a second glass
action in one sheet; the design review finds that case. The rule cases are in
`tools/tests/test_code_quality.py` (hits, clean lines, and the four excluded paths with a sibling path that is not
excluded).

### Four pages from `main` with no veil

Commits of other sessions on 2026-11-26 added four pages with a plain `Form` or `List`: the ChatGPT plan page, the
book transfer form, the backup deletion page, and the purchase choice of a refund. They use `LumenForm` or
`LumenList` now, and their plain labeled values and one caption use `Lumen.secondaryInk`. Text, actions, and
identifiers did not change.

### 8.2 Documents

DESIGN.md, section 9 (stage boundary and the lint note), section 10 (light in a transition: an iPad split view
has one light), the Lumen foundation (status, aurora loop, component table with `lumenSplitPage()` and
`lumenPrimaryAction()`), `docs/code-quality.md`, and `docs/comment-issues.md` (four resolved bar material items
removed). `git diff 0e16e3f36 -- DESIGN.md docs/design` was read: the notes "not built", "until stage 2", and "no
pushed page shows the light" are gone from built parts. The section 9 list "Not built" keeps the bordered docked
actions, the system secondary label, the bar next to the undo banner, the unmeasured contrast of the docked-strip
text, and the iPad check on the 11-inch model only.

### 1.4 System secondary label

Explicit `.secondary` text in `Sources/VeyrandiUI` after this slice: none on a page, a veil, or a card. One
chevron glyph in `Chrome/SpaceMenu.swift:79` (root chrome of another session group, a glyph on a control) and the
chevron of the `DifferenceCard` page variant (`.tertiary`, previews and the Mac render test only) remain.

The system still draws its own secondary label (counts from a source search, approximate):

| Kind | Count | Smallest fix | Cost |
| --- | --- | --- | --- |
| Labeled row whose value is not one plain text (a value in a condition, a value with a modifier, a field) | about 269 of 473 `LabeledContent`; 204 already have the ink | Set the hierarchical styles once in `LumenForm` and `LumenList`: `.foregroundStyle(.primary, Lumen.secondaryInk)`, if the system value uses the hierarchical secondary style | One line in the design system; not verified. Needs a veil contrast UI test (`assertVeilTextContrast`) on one form with such rows |
| Value of a menu picker | 14 explicit menu pickers; the default style of about 170 more pickers in a form | The same line, if the picker value uses the hierarchical style; else a design system picker row | As above; not verified |
| Text field placeholder | 150 text fields | A `prompt:` with the ink for each field, or a design system field | 150 call sites, or one new component |
| Two labeled values that stayed on the system style for a length limit | 2 (`NativeWaitDecisionSheet.swift`, `NativeCaptureImageInput.swift`) | Split the line or the file, then add the ink | Two small edits |

Task 1.4 stays open; the known issue stays in `LumenAuroraContrastTests`.

### 8.3 Checks

| Check | Exit | Result |
| --- | --- | --- |
| `./tools/lint.sh` (final code) | 0 | No finding |
| `./tools/lint.sh` (mutation) | 2 | The two expected findings, above |
| `python3 -m pytest -q tools/tests/test_code_quality.py` | 0 | 13 passed, 20 subtests |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | Valid |
| `npm run spec:check` | 0 | 0 blocking issues |
| `git diff --check` | 0 | No finding |
| `swift test --filter VeyrandiCardTests` | 1 | One case fails: `DifferenceCardRenderTests` `positive` (OCR misses "You earned"). The same case fails on `0e16e3f36` with the original card. With the padding of the page variant removed, `estimateDark` failed too; the padding is kept and `estimateDark` passes |
| `tools/test-ios.sh ui` NativeBackupTests, NativeRecordPageTests, NativeDebtTests, NativeBudgetInputTests, NativeEntryTests, NativeCatalogTests | 137 | The slot stopped the run at 45 minutes. 19 passed, 15 failed; NativeRecordPageTests did not start |
| `tools/test-ios.sh ui` with the 7 failed or not run tests | 1 | 7 failed |
| `tools/test-ios.sh ui` NativeBackupTests and NativeDebtTests cases on `0e16e3f36` | 1 | Both fail with the same error |

Classification of the UI failures (first run; the rerun gives the same errors, and the refund test fails in the same way): 14 of 15 fail with "Neither element nor any descendant has keyboard focus" when
a test types into a text field of the setup or of a form. Two of them fail in the same way on `0e16e3f36`, the
revision before this slice, on the same Simulator: known on `main` (or this Simulator), not caused by this change.
`NativeBudgetInputTests/testDoneDismissesLimitKeyboardAcrossRotationAtLargestTextSize` fails on the visible Limit
label after a rotation, in both runs; this slice does not change that form other than the docked action style,
which is the same style. It was not run on `0e16e3f36`.

### Limits of this slice

- The four moved pages and the refund choice list have no passed UI test and no capture: their tests stop at the
  keyboard failure before they open the page. The build of the UI runs compiles them.
- Not run: the complete UI lane, the iPad lane, the e2e and snapshot lanes, the analysis lane, and
  `./tools/check.sh`. The iPad split view and the root chrome did not change in this slice.
- The 70% halo behind the ring amounts of `NativeRadialPlanChart.swift:117` (`.background.opacity(0.7)`) is a
  translucent fill that a screen sets; the rule does not match it. Open for the owner.
- Unrelated finding from earlier slices: `NativeAISettings.swift` length; `./tools/lint.sh` reports no finding
  on this revision.

## Slice 9: system secondary labels and final checks (2026-11-27 and 2026-11-28)

Revision: branch `claude/heuristic-franklin-316981` on `602829c0f` (`main`); commits `d2790f654` (code and
tests) and `5150ca1cc` (documents). Logs, captures, and result bundles are in the shared notes folder of the
session group, `surface-close/`. Dedicated Simulators, created for this slice and deleted after it: iPhone 17,
iPhone 18 Pro Max, and iPad Pro 11-inch (M5), all iOS 27.0 (24A434). Load is the 1-minute load average at the
end of each run.

### Keyboard focus error ("Neither element nor any descendant has keyboard focus")

Cause: on an iPhone 17 (874 points high), the docked "Create account" strip of the setup form (the reason line
and the glass action) moves up with the keyboard and covers the balance row. A test that types the account name
and then taps `native.setup.opening` at its frame taps the strip. The focus stays on the account field, and
`typeText` fails. The screen recording of the failure shows the covered row.

| Run | Revision, Simulator | Exit | Load | Result |
| --- | --- | --- | --- | --- |
| `NativeBackupTests/testDeletingAManagedBackupRequiresConfirmationForItsFile` | `602829c0f`, new iPhone 17 | 1 | 87 | Same error |
| The same test | `602829c0f`, new iPhone 18 Pro Max | 0 | 151 | Passed |

- Not the Simulator setup: the hardware keyboard is off, the software keyboard shows, and a new tall Simulator
  passes. The long-used Simulator of earlier lanes is an iPhone 18 Pro Max, where the row stays above the strip.
- Not this change: the error occurs on `9a72e257` (before the strips moved to `safeAreaBar`) and on `602829c0f`.
- The shared helper `typeSetupOpening` (`UITests/ShellUITestSupport.swift`) already moves the field above the
  strip before the tap (`prepareNativeSetupControl`). The failing tests have their own inline setup.
- A fix of the same error is on the branches of the UI test speed sessions, not on `main`: they start these
  tests in prepared books (`launchPreparedShell`), with no setup typing: `claude/ui-speed-capital-9c83f4`
  (`c41657c77`: NativeBackupTests, NativeAccountRowIdentityTests), `claude/ui-speed-records-945c8a`
  (`9eab76555`: NativeRecordPageTests, NativeCatalogTests, part of NativeEntryTests), and
  `claude/ui-speed-planning-49a0c9` (NativeDebtTests). This slice adds no second fix. The tests that still
  type the setup inline fail on an iPhone 17 until those branches land.

### `VeyrandiCardTests` case `positive`

Corrected on `main` by `36fe7e7da` ("test(card): retain full-image text alongside line crops"): the OCR of the
line crops lost "You earned". `build-gate -- swift test --jobs 4 --filter VeyrandiCardTests` on `602829c0f`:
exit 0 three times (84 tests). Not in the area of this change.

### 1.4 System secondary label

| Kind | Result | Change |
| --- | --- | --- |
| Value of a labeled row (`LabeledContent`) | Ink | `LumenLabeledContentStyle` in `lumenListRows()`: the value gets `Lumen.secondaryInk`; the label does not change |
| Value of a menu picker and of a default picker | Tint, not the system secondary label, on `main` and on the branch | None |
| Button row and `NavigationLink` row | Tint kept | None |
| Text field and secure field placeholder (150 fields) | Ink | The label or the prompt of each field gets the ink; SwiftUI has no environment value for the placeholder color |
| Price of the wait decision, crop amount | Ink | The types are split for the SwiftLint length limits |

The first try, one `.foregroundStyle(.primary, Lumen.secondaryInk)` on the rows, did not reach the placeholders
and changed the tinted "Import a bank file" button to black (18.39:1 against 5.91:1 for the tint). The second
try, `LabeledContent(configuration).foregroundStyle(.primary, ink)` in a style, made the value "No limit" black
(19.17:1). The final style sets the ink on the value only.

`NativeSystemLabelContrastTests` (new) measures, with `NativeExactValuePixels.assertVeilTextContrast` and the
same pixel rule for the two placeholders: the setup form, and the appearance, interface, and AI analysis pages of
Settings, in light and dark appearance.

| Reading (light / dark) | Before | After |
| --- | --- | --- |
| Placeholder "Account name" | 1.69:1 / 2.46:1 | 4.88 to 5.01:1 / 6.91:1 |
| Placeholder "Balance on …" | not measured | 4.97 to 5.04:1 / 7.16:1 |
| "No limit" (labeled value in a condition, in a `NavigationLink`) | 3.32:1 / not measured | 5.18:1 / 7.0 to 7.3:1 |
| Menu picker values "System setting", "Slate" | | 5.93 to 6.04:1 / 8.19 to 8.39:1 |
| Default picker value "Bank" | | 5.94 to 5.97:1 / 8.18:1 |
| "Import a bank file" (tint) | | 5.91 to 5.99:1 / 8.85:1 |

`LumenAuroraContrastTests`: the test `systemSecondaryTextKeepsItsContrast` and its known issue are removed; the
secondary ink stays in `textKeepsItsContrast`.

| Check | Exit | Load | Result |
| --- | --- | --- | --- |
| `tools/test-ios.sh unit VeyrandiShellTests/LumenAuroraContrastTests` | 0 | 8.5 | Passed |
| The same, light ink alpha 0.770 lowered to 0.600 | 1 | 11.3 | Fails: "secondary ink on the page is 3.04" |
| `tools/test-ios.sh ui VeyrandiUITests/NativeSystemLabelContrastTests` | 0 | 9.9 | 2 passed |
| The light case with the lowered ink | 1 | 18.2 | Fails: placeholder 3.24:1 |

The color set was restored after the mutation runs (`git status` clean for it).

### Independent review

One `reviewer` pass on `d2790f654` (the patch, the acceptance criteria, and the check results): no defect in the
Swift code; each rewrapped modifier stays on its field. Two stale documents (section 9 still described the known
issue; `docs/comment-issues.md` listed it as open) are corrected in `5150ca1cc`, and the Lumen foundation names
the value ink. Risks that it could not confirm: the typed text of a field inside a labeled row now uses the ink
(the system drew it with the secondary label before), a control inside a labeled value, and the Ask AI composer
placeholder on glass (not measured).

### 8.3 Checks

| Check | Exit | Load | Result |
| --- | --- | --- | --- |
| `./tools/lint.sh` | 0 | 44.9 | No finding |
| `build-gate -- swift test --jobs 4` | 0 | 21.5 | 1456 tests passed |
| `tools/test-ios.sh ipad` (iPad Pro 11-inch) | 0 | 12.3 | 16 of 16 passed |
| `ui` NativeSystemLabelContrastTests, NativeBackupTests, NativeDebtTests, NativeCatalogTests, NativeRecordPageTests, NativeAccountRowIdentityTests (iPhone 17) | 1 | 10.9 | 2 passed; 24 fail with the keyboard focus error in the setup |
| `ui` NativeEntryTests (iPhone 17), in two runs (the slot stopped the first at 45 minutes, exit 137) | 1 | 11.9, 26.4 | 55 passed; 3 keyboard focus error; 4 "The failure feedback must be available." |
| `ui` NativeBudgetInputTests, NativePlanningContrastTests (iPhone 17) | 1 | 13.1 | 5 passed; 2 rotation cases fail ("Keep the complete active Limit clear …"); 3 keyboard focus error |
| `ui` the setup-blocked classes on the iPhone 18 Pro Max, in batches | 1 | 7.0 to 11.6 | 22 passed (NativeBackupTests 11 of 12, NativeRecordPageTests 10, NativeCatalogTests, NativeAccountRowIdentityTests); NativeDebtTests fails; one backup case hangs (below) |
| `ui` NativePlanningContrastTests (iPhone 18 Pro Max) | 1 | 11.0 | 2 passed; the light budget case fails ("The installed app must answer its actual request.") |

Classification of each remaining failure:

| Failure | Proof |
| --- | --- |
| Keyboard focus error in the setup (iPhone 17) | Fails on `602829c0f` on a new iPhone 17; cause above; fix on the UI test speed branches |
| 4 NativeEntryTests failure feedback cases | All four fail in the same way on `602829c0f` (exit 1, load 11.1 and 16.0) |
| `testDoneDismissesLimitKeyboardAcrossRotationAtLargestTextSize` | Fails in the same way on `602829c0f` (exit 1, load 10.2) |
| `testDoneDismissesLimitKeyboardAcrossRotation` | Unstable: alone on the branch, fail then pass (load 10.2, 14.8); passes on `602829c0f` |
| `NativeDebtTests` (after the relaunch the Capital tab does not open) | Fails on the branch two times alone and in the same way on `602829c0f` (exit 1, load 8.9) |
| `testLightBudgetRegularLimitAndMeaningfulCaptionContrast` (no app response in 10 seconds) | Fails on the branch three times and in the same way on `602829c0f` (exit 1, load 8.3) |
| `testLostAcknowledgementRestorePreparationCanReviewOriginalAgain` (the app does not become idle after the relaunch) | Unstable: on the branch it hangs three times and passes one time; on `602829c0f` it passes one time and hangs one time |

`./tools/analyze.sh --changed-since refs/heads/main` did not finish. The new UI test file changes
`Veyrandi.xcodeproj/project.pbxproj`, so the scope is all 2833 files. With 4 groups the slot stopped the run at 45
minutes (exit 137, load 46.3) after the build of all targets and about 775 of the analyzed files; with 12 groups
the rate stayed near 17 files a minute, and the run was stopped. The build had one compiler warning, in the
existing test call `NativeRadialPlanChart.targetsFit` (main actor call in `#expect`), which this change does not
touch. Not run: the e2e and snapshot lanes (the snapshot baselines show the root shell only).

Task 1.4 is complete. Task 8.3 stays open: each UI failure is shown outside this change above, but the selected
analysis lane did not complete inside the 45-minute slot. The change is not archived.

| Check | Exit | Result |
| --- | --- | --- |
| `./tools/openspec.sh validate extend-surface-layers --strict --no-interactive` | 0 | Valid |
| `npm run spec:check` | 0 | 0 blocking issues |

## Slice 10: keyboard focus defect and the final analysis (2026-11-28)

Revision: commits `acf3a1702`, `534520253`, `26edbdc6f`, `7e36555d4` on `3339c4bd8`. Simulators, created for this
slice and deleted after it: iPhone 17, iPhone 17e (the smallest current iPhone type of iOS 27.0), iPad Pro 11-inch
(M5).

### Cause and correction

The keyboard focus error is a defect of the setup form, not of `lumenPrimaryAction()` (a button style only). With
the name field focused on an iPhone 17, the docked "Create account" strip moves up with the keyboard and covers
the balance field, so a tap on that field goes to the strip.

- `lumenRevealsFocus(_:)` (design system): after a focus change, the focused row scrolls to the top of the visible
  area, also after the keyboard changes the bottom content inset. The reveal stops at the first user scroll,
  because a drag moves the keyboard interactively and the reveal must not undo the drag.
- `lumenRowID(_:)`: `lumenListRows` builds each row again, and a plain `.id` on a row is lost for
  `ScrollViewReader` (a run with `.id` did not scroll). The row id is the identity of the rebuilt row.
- The setup form uses both, and shows its title inline while a field is focused: the half-collapsed large
  title stayed under the Back button and took about 50 points on an iPhone 17e.
- Tried and removed: the same reveal in the debt, goal, and cash budget forms. In the debt form it moved the
  rate field under the keyboard (`NativeDebtInterestTests` failed with it and passed without it).
- New `NativeSetupKeyboardTests`: the balance field stays above the docked action while the name is focused,
  and the focused name stays above it at the largest text size. Captures: `surface-close/captures/`.

### Checks

| Check | Revision | Exit | Load | Result |
| --- | --- | --- | --- | --- |
| `NativeAccountRowIdentityTests` and `NativeBackupTests/testDeletingAManagedBackupRequiresConfirmationForItsFile`, iPhone 17, each alone two times | `acf3a1702` | 0 (4 runs) | 7.6 to 14.9 | Passed |
| The same with `NativeSetupKeyboardTests`, iPhone 17, two times | `26edbdc6f` | 0, 0 | 60, 29 | Passed |
| The same, iPhone 17e | `26edbdc6f` | 0 | 23 | Passed |
| `NativeSetupKeyboardTests`, iPhone 17 two times and iPhone 17e | `534520253` | 0 | 9 to 128 | Passed |
| `NativeSystemLabelContrastTests` light case alone, three times | `26edbdc6f` | 0 | 8 to 21 | Passed |
| `tools/test-ios.sh ipad` | `534520253` | 0 | 9.1 | 16 of 16 |
| `./tools/lint.sh` | `7e36555d4` | 0 | | No finding |
| `VEYRANDI_SLOT_LIMIT=14400 ./tools/analyze.sh --changed-since refs/heads/main` | `26edbdc6f` | 1 | 10.1 start, 274 end | 2 h 43 min, all 2834 files; 30 `unused_import` findings, none in a file of this change |

Analysis findings (outside this change; the files and the modules are not changed here):
`App/NativeStoreLog.swift`, `Sources/VeyrandiApplication/Data/NativeDataEventRetention.swift`, 27 files of
`Sources/VeyrandiPersistence`, and `Tests/VeyrandiPersistenceTests/Agent/NativeAgentReportToolsTests.swift`.

UI classes of the changed screens on the iPhone 17:

| Batch | Revision | Exit | Load | Result |
| --- | --- | --- | --- | --- |
| Round 2: NativeAccountRowIdentityTests, NativeCatalogTests, NativeDebtTests, NativeSystemLabelContrastTests, NativeRecordPageTests | `acf3a1702` | 1 | 7.1 | 14 passed; the light contrast case failed (1.72:1, scroll edge) |
| Round 2: NativeBackupTests | `acf3a1702` | 0 | 31.8 | 11 of 11 |
| Round 2: NativeEntryTests, two batches | `acf3a1702` | 1, 1 | 7.6, 6.9 | 57 passed; 4 failure feedback cases (known on `main`); `testRussianLargestFocusedEntryActionsAcrossRotation` (then 2 of 2 alone) |
| Round 2: NativeBudgetInputTests, NativePlanningContrastTests | `acf3a1702` | 1 | 8.9 | 8 passed; both rotation cases (known on `main`) |
| Round 8: the same classes and NativeDebtInterestTests, goal and cash classes | `26edbdc6f` | 1 | 26 to 316 | 89 passed, 15 failed (below) |

Round 8 failures (15): 2 failure feedback cases and `testDoneDismissesLimitKeyboardAcrossRotation`, which fail on
`main` (`602829c0f`); 7 largest-text cases that failed in the setup helper ("The complete setup control must be
visible …"), because the reveal undid the helper's drag (corrected in `7e36555d4`); the light budget contrast
(1.06:1) and the monthly limit reading (1.69:1) at loads above 230; two backup discard cases and
`testQuestionShowsACheckedAnswerEvidenceAndADurableHistory` (`XCTAssertTrue failed`), which passed in round 2
and were not classified.

### Accepted gaps (owner decision of 2026-11-28)

The owner accepted the result above and closed the change. Not verified: `7e36555d4` on the UI classes (a run at
load 887 failed, and the next run waited more than an hour for a slot), the analysis of `7e36555d4`, and the three
unclassified cases of round 8. The e2e and snapshot lanes were not run.
