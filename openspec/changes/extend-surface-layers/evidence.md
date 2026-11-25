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
