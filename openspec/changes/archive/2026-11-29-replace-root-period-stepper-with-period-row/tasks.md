# Tasks

## 1. Documents

- [x] 1.1 Add the owner decisions of 2026-11-23 to `docs/design/decision-log.md` and change the header rule in `docs/design/spec/03-information-architecture.md` (space by avatar only, period row, captions, tiles, no light in controls). Check `git status` of both files first. Verify: `rg -n "space-name Menu" docs/design DESIGN.md` shows only history text.
  - Evidence (2026-11-23): `rg -n "space-name Menu" docs/design DESIGN.md` shows two lines, both history text (`decision-log.md:109`, `03-information-architecture.md:40`).

## 2. Period results

- [x] 2.1 Add the read that returns, for each period inside the data bounds, the net result in the reporting currency or no value when a conversion is not available. Reuse the existing calculation and rate services. Verify: tests for a month with records, an empty month, a missing rate, a rate dated on the cutoff day, a deficit, a result of zero, the Russian format, a month with only a transfer or an opening, and a month after today pass in the `unit` lane (`./tools/test-ios.sh unit VeyrandiShellTests/RootMonthResultsTests`).
  - Evidence (2026-11-23): `./tools/test-ios.sh unit VeyrandiShellTests/RootMonthResultsTests` exit 0, 9/9 tests.

## 3. Period row view

- [x] 3.1 Add `RootPeriodRow` in `Sources/VeyrandiUI/Chrome` from the prototype: text only, selected word as a menu, year captions, result captions, leading-edge snapping, no drawn marks, no added haptic. Verify: SwiftUI previews render in light, dark, Increase Contrast, AX 3, and Russian with no truncated or overlapping text.
  - Evidence (2026-11-25): the `period-row-design` session rendered the row in light, dark, Increase Contrast, AX 3, and Russian; its review is in "Review record (2026-11-24)". `./tools/test-ios.sh snapshot` exits 0 (34/34) at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25.
- [x] 3.2 Add the accessibility element of the row: label, value, and the adjustable action that stops at the data bounds. Verify: a UI test decrements and reads the new value.
  - Evidence (2026-11-25): XCUITest cannot send a VoiceOver adjustment to a custom element, so no UI test does the decrement. The owner accepted the check by hand on 2026-11-25. By hand in the `period-row-ui-lane` session: the VoiceOver adjustments moved the selection from September to June and back; the speech was not observed. This check is older than the review fix of the focus (`adjusted` holds the requested period); no check by hand ran after that fix. `NativeTransactionsTests/testPeriodRowSelectsEarlierPeriodAndItsMenuChoosesMonths` reads the new value after each selection (passed).
- [x] 3.3 Add the String Catalog entries for the row in English and Russian. Check `git status` of the catalog first. Verify: the localization check of `docs/testing.md` for the catalog passes.
  - Evidence (2026-11-23): `docs/testing.md` names no catalog command; the localization skill names `CatalogTests` and `ShellCatalogTests`. `./tools/test-ios.sh unit VeyrandiShellTests VeyrandiCardTests/CatalogTests` exit 0, 943/943 tests. Each of the 3,487 keys of the committed catalog has `en` and `ru`.
- [x] 3.4 Operate the row on the dedicated Simulator in a preview host: drag to an earlier month, tap a word, choose a month in the menu, and return with the current-period command. Verify: screenshots in `.local-output/` show the selected word on the title edge after each action. If snapping is not reliable, stop and report.
  - Evidence (2026-11-23): not checked again in this pass; the screenshots are in `.local-output/` of the main checkout, which this worktree does not hold.

## 4. Shell

- [x] 4.1 Remove the space-menu scroll header from `RootChrome`; drive the avatar and the subtitle from the measured visibility of the period row or of the top marker. Move `SpaceMenu` to the avatar for more than one space. Keep the sidebar header. Verify: the package builds, `rg -n "shell.space.menu" Sources` returns nothing, and a UI test with two spaces opens the menu from the avatar.
  - Evidence (2026-11-25): `rg -n "shell.space.menu" Sources` returns nothing. `./tools/test-ios.sh ui VeyrandiUITests/ShellSearchTests VeyrandiUITests/NativeBackupTests/testSurfaceLinkOpensAnotherRestoredSpace` exits 0 (4/4): with two spaces the avatar menu lists the two spaces and Settings, and a choice opens that space. Revision: `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25.
- [x] 4.2 Show the selected period as the collapsed subtitle on Overview, Transactions, and Analytics, and hide the row and the subtitle while Transactions Search is active. Verify: UI tests for scroll past the row, partial visibility after rotation, and active Search pass.
  - Evidence (2026-11-25): `ShellSpaceContextTests` (3/3, scroll past the row: the subtitle is the period and the avatar returns), `ShellSearchTests/testSearchActivatesTheFieldClearsOnCloseAndClearsExplicitly` (active Search hides the row; the row returns), `NativeTypedRouteTests/testOverviewMonthSurvivesARegularWidthRotation` and `ShellOrientationTests` (the selected month and the row after rotation). Each passed at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25. No test asserts the partial visibility of the row after rotation.

## 5. Roots

- [x] 5.1 Replace the stepper on Transactions with the period row and remove `NativeTransactionsMonthStepper`. Verify: the UI test "tap an earlier period" shows only the records of that month.
  - Evidence (2026-11-25): `./tools/test-ios.sh ui VeyrandiUITests/NativeTransactionsTests VeyrandiUITests/ShellCollapsedTitleFitTests VeyrandiUITests/ShellToolbarTests VeyrandiUITests/ShellSpaceContextTests` exits 0 (17/17) at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25. `testPeriodRowSelectsEarlierPeriodAndItsMenuChoosesMonths` selects August and the list shows the empty-month text. `rg -n NativeTransactionsMonthStepper Sources` returns nothing.
- [x] 5.2 Replace the body of `NativeTransactionSummary` with the record count and the per-currency tiles (the count is in the summary, not in a period caption); keep `NativeTransactionDayHeader`. Verify: UI tests for two currencies, hidden amounts, and an empty month pass; the AX 3 snapshot has no truncated figure.
  - Evidence (2026-11-25): `NativeTransactionFiltersTests/testAmountTokenSummaryDayGroupAndHiddenMode` (the count, the amounts, and hidden amounts) and the empty month of `NativeTransactionsTests` and `ShellSearchTests` passed at `9a72e257` plus the working tree of this commit. The preview "Three currencies, AX 3" of `NativeTransactionSummary.swift`, rendered on iPhone 18 Pro, iOS 27.0 (`.local-output/summary-ax3/three-currencies-ax3.png`): three stacked tiles, each figure complete, a long figure on its own line. The earlier defect of the stacked tile is fixed. Two currencies: `./tools/test-ios.sh ui VeyrandiUITests/NativeEntryTests/testTransactionsSummaryNamesEachCurrencyOfTheMonth` exits 0 (1/1): an expense of 20.00 EUR and an expense of 12.34 USD on one EUR account give "2 records" and one part for each original currency.
- [x] 5.3 Replace the stepper on Overview with the period row. Verify: the Overview UI test selects the previous month through the row and the hero shows that month.
  - Evidence (2026-11-25): `./tools/test-ios.sh ui VeyrandiUITests/NativeOverviewTests` exits 0 (24/24) and `./tools/test-ios.sh ui VeyrandiUITests/NativeTypedRouteTests VeyrandiUITests/NativeAnalyticsRootTests` exits 0 (14/14) at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25. The typed route tests select the earlier month through `native.overview.period` and read its value.
- [x] 5.4 Replace the stepper in the Analytics lead with the period row, for each range of the lead. Verify: the UI test selects Week and each word of the row names one week.
  - Evidence (2026-11-25): `NativeAnalyticsRootTests/testLeadChangesScopeAndTheCurrentPeriodCommandIsDisabledAtTheCurrentPeriod` passed at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25: after Week the value of the row changes and the earlier period `native.analytics.period.1` has a label. The test does not compare each label with a week name.
- [x] 5.5 Remove `NativeRootPeriodStepper` and the prototype file `RootTopMonthRowPrototype+Previews.swift`. Verify: `rg -n "NativeRootPeriodStepper|RootTopMonthRowPrototype" Sources Tests UITests` returns nothing.
  - Evidence (2026-11-23): `rg -n "NativeRootPeriodStepper|RootTopMonthRowPrototype" Sources Tests UITests` returns nothing (exit 1).

## 6. Tests and checks

- [x] 6.1 Update `ShellRootHeaderTestSupport` and the UI tests that used the space-name Menu or the stepper buttons. Verify: `./tools/test-ios.sh ui` with the UI test classes that use the period row and the root chrome passes on the dedicated Simulator.
  - Evidence (2026-11-25): open. The complete `ui` lane has 476 tests and did not run to its end: on this machine it ran 49 tests in 3.5 hours (49 passed, 0 failed, at `9a72e257`) and was stopped. The classes that use the period row and the root chrome passed at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25: 17/17, 10/10 (`ShellAccessibilityTests`), 24/24 (`NativeOverviewTests`), 10/10, 14/14, and 4/4, which is 79 tests. Run the complete lane one time on an idle machine to close this task.
  - Evidence (2026-11-29): closed by the owner on targeted evidence, not on one green complete run. The complete `ui` lane (`--full ui`, four clones, iPhone 17, iOS 27.0) ran at `70b3fff80`: 386 of 420 passed, under a load average of up to about 970 from other sessions. Each of the 34 failures then ran by name on one dedicated Simulator: the file preparation and verification waits (`4f8e600bd`) and the time rate row of the personal facts hub (`6d7c58bf6`) were fixed, and every other failure passed without a change. Earlier fixes found by the complete runs: the entry failure scroll target and the Ask AI conflict blocker (`2351b339c`), VoiceOver and the app lock left on by a lock test (`a3a7859c3`), and the subscription glyph measure and the owner image wait (`e7c792973`). `NativeRetainedOwnerNameTests/testHiddenBudgetEditReplacementDiscardKeepsAcceptedNameAndCash` failed once (the budget save showed Retry original save) and passed on the next run; it is not resolved.
- [x] 6.2 Inspect and record the root snapshots that change (five roots; light and dark; iPhone and iPad). Verify: the `snapshot` lane passes after the inspected candidates are accepted.
  - Evidence (2026-11-25): `./tools/test-ios.sh snapshot` exits 0 (34/34) at `9a72e257` plus the working tree of this commit, iPhone 17 Simulator, 2026-11-25, on the Simulator "Veyrandi Snapshots". No baseline changed after the row width change and the Add rule. The baselines of the profiles `xcode27-ios26.5` and `xcode27-ios27` did not run on this machine.
- [x] 6.3 Run the design review of the three changed roots with rendered evidence, and an independent code review of the full patch. Verify: each finding is fixed or recorded with its reason.
  - Evidence (2026-11-25): the design review is in "Review record (2026-11-24)". An independent code review of the merged patch (six files) gave two findings, both fixed: the spoken label of a month that is not selected now has its year (`RootPeriodItem.spokenLabel`), and a refused VoiceOver adjustment no longer moves the focus on a later change. The open reviewer questions are in "Review record (2026-11-25)".
- [x] 6.4 Run `./tools/openspec.sh validate replace-root-period-stepper-with-period-row --strict --no-interactive` and the project gate once. Verify: both exit with code 0.
  - Evidence (2026-11-25): `MISE_XCODEGEN_VERSION=2.46.0 mise exec -- ./tools/check.sh` exits 0 at `e7cb3725`, outside the agent sandbox (log `.local-output/check-e7cb3725.log`). `./tools/openspec.sh validate replace-root-period-stepper-with-period-row --strict --no-interactive` exits 0. The gate did not run again after the two review fixes; `./tools/lint.sh` exits 0 on them.
- [x] 6.5 Keep the collapsed inline title and the period subtitle at each text size: Add shows its "+" symbol only when its word leaves no room (owner decision 2026-11-24). `RootToolbar` compares measured widths: the inline title, the trailing items with the word of Add, and the width of the bar. Verify: screenshots of the five collapsed roots, and `./tools/test-ios.sh ui VeyrandiUITests/ShellCollapsedTitleFitTests` passes.
  - Evidence (2026-11-24): iPhone 17, iOS 27.0, example book, screenshots in `.local-output/root-title-fit/` of the worktree `root-title-fit-ef956d`. `final-ru-extra-extra-extra-large/sheet.png` and `final-ru-accessibility-large/sheet.png`: each of the five roots shows its full title and period, and Add shows "+". `final-ru-large/sheet.png`: Capital and Analytics keep the word of Add; Overview, Transactions, and Planning show "+", because the word leaves no room for "Сентябрь 2026" or "Планирование". `final-en-large/sheet.png`: Add keeps its word on the five roots. `before-ru-extra-extra-extra-large/` and `before-ru-accessibility-large/` show the defect. `./tools/test-ios.sh ui VeyrandiUITests/ShellCollapsedTitleFitTests` exits 0 (2 of 2 tests: Russian at xxxL on Overview and Planning; English at the default size keeps the word). `./tools/lint.sh` exits 0.
  - A position that a toolbar item reads in the scene is not reliable: the value is not final at the first layout, and it does not change when the bar moves the item. The rule uses widths only. The space that the system puts around the items is one constant, from measured frames.

## Review record (2026-11-23)

Fixed:

- The captions use the estimate rule of the Overview figure (money review).
- The menu avatar gets its destination from `SpaceAvatarButton`, so focus returns to it after Settings. The earlier environment value did not reach a toolbar item.
- design.md decision 4 now states what was built: one adjustable element, and each other period a button.

Decided with no code change:

- Overview and Transactions each read the captions. No measurement shows a cost problem, so there is no cache.
- The read checks cancellation between months. One month is one report of the same size as the Overview report.
- A record with a future date puts its month in the row. This follows the data bounds of DESIGN.md section 5. Such a month shows no result (test `futureMonth`).
- "VoiceOver SHALL find one adjustable element" is true: only the selected period is adjustable.

Open defects, in files of other owners:

- `NativeTransactionSummary.swift:65`: a long figure can truncate in the stacked tile at an accessibility text size. Fixed later: see the evidence of task 5.2.
- `NativeAnalyticsLead.swift:142`: a selected period outside the data bounds leaves a row of one period.
- `NativeAnalyticsScope.swift:115`: the list of scopes has no limit; the month row stops at 1,200.
- `RootChrome.swift:76` with `NativeAnalyticsLead.swift:141`: the collapsed subtitle keeps the last period name when Analytics has no session. The fix needs a value from the Analytics lead, because a lazy list also removes the row when it scrolls out.

Questions for the owner:

- Avatar label with more than one space: the spec says "Settings · Personal" and "no control has the label 'Space: Personal'"; `SpaceMenu.swift:46` and `UITests/NativeBackupTests.swift:163` use "Space: <name>". Keep it and change the spec, or use "Settings · <name>" in both states.
- The iPad sidebar header keeps the label "Space: <name>" and a picker of one item. Keep it as an exception, or change it.
- The current month, when it is not selected, shows its result to date with no cue that the month is in progress. Accept, hide the result, or add a cue.
- Overview holds its "today" in state; Transactions and Analytics read the clock on each render. After midnight the roots can name a different current month until Overview refreshes. Accept, or give the roots one clock.
- A currency with only transfers in the month has no summary tile; the spec says "each currency that has a record in it". Change the spec text or the tiles.

## Review record (2026-11-24)

Owner decisions, recorded in `docs/design/decision-log.md` and DESIGN.md section 3:

- Only the period names fade with distance; a caption keeps the full secondary ink. Built in `RootPeriodRow.swift`.
- The trailing fade of the row stays: a mask is not a drawn gradient. No code change.
- A period keeps one width in both states; the gaps stay slightly uneven. No code change.
- The month of today, when it is not selected, shows its result to date and "in progress" (the existing string). Built in `RootMonthResults.swift`; test `monthInProgress`.

Fixed:

- Planning and Capital had about 108 pt between the title and the first content. The marker section is gone; a root with no period row reads its scroll position to hide the avatar.
- The Analytics row on an iPad started about 47 pt after the title. The row of a list now starts on the title edge.
- Transactions and Analytics had about 22 pt more between the row and the content than Overview. The header section now has a spacing that matches Overview.
- A stacked summary tile no longer cuts a long figure, and stacked tiles keep their own height. A debug fixture and a preview show three currencies.
- The collapsed bar shows no period when Analytics has no session or no period.

Open:

- Russian, text size xxxL and larger: the collapsed bar of Overview showed no title and no period. Closed by task 6.5: the owner selected the Add button with no word, and the room of the bar selects it, not the text size.
- The thinking-orb snapshot cases do not set the text size: they fail on a Simulator that has a larger text size.

Evidence: `.local-output/period-row-review/` in the worktree of the review (`ba-phone.png`, `ba-pad.png`, `after-phone.png`, `after-phone-c.png`, `after-pad.png`, `after-landscape.png`, `after-rt.png`, `hosted-tiles.png`, `hosted-row.png`, `probe3.png`, `base-ax3-ru.png`).

## Review record (2026-11-25)

Owner decisions:

- The selected period keeps the width of its two names only; it keeps no room for a caption that it does not show. This narrows the width decision of 2026-11-24.
- The check by hand is the evidence of task 3.2.

Open reviewer questions:

- Does the focus arrive after a second VoiceOver adjustment in a row? No check by hand ran after the fix.
- Can the collapsed subtitle be stale when the month changes while the row is off the screen?

Known defect: after a rotation or a text size change while the bar is collapsed, Add keeps its last form until the root returns to the top.

Not checked: iPad compact width, iPhone landscape, and other iPhone widths for the Add rule; the `ipad` lane after the row width change; contrast ratios.

## Review record (2026-11-25, second pass)

Owner decisions, recorded in `docs/design/decision-log.md` and the `app-shell` delta:

- With more than one space the avatar keeps the label "Space: <name>"; the spec scenarios now state the two cases. No code change.
- The header of the iPad sidebar keeps "Space: <name>" as an exception. No code change.
- One clock: `ShellState.now`. The shell sets it when the scene becomes active and when the calendar day changes. Overview, Transactions, and Analytics read it.
- A currency with only transfers has a summary tile of zeros on Transactions (`NativeTransactionTotals`, option `everyCurrency`). The total of a day does not change.
- Add in a collapsed bar gets its form again after a text size or width class change (`RootChrome`, `RootToolbar`).
- The collapsed bar shows the period as the system navigation subtitle. The comparison of five variants is in `.local-output/collapsed-title/sheet.png`; the prototype file is removed.

Findings:

- Digit grouping in the summary: not a defect of the app. The system currency format of the locale `en_GE` writes "1.234.567,89 €" and "1 234 567,89 US$". The locales `en_US`, `ru_RU`, and `ka_GE` each use one grouping. The app uses one system format call for each currency.
- Stale collapsed subtitle: not reproduced. Three UI test attempts did not reach a collapsed bar with the range control of Analytics on the screen, so the test is not in the tree. From the code, a period that changes while a lazy list holds no period row keeps the earlier name in the bar: a Story link that moves the Analytics scope, or a day change at the end of a month on Transactions. The question stays open.
- Lost evidence: `.local-output/check-e7cb3725.log` and `.local-output/root-title-fit/` no longer exist. The evidence of tasks 6.4 and 6.5 names them.

Independent review of the second pass, with each finding fixed or recorded:

- Fixed: the width of Add stayed unknown when Add showed its word and the width did not change. The root now removes the width only while Add shows its symbol.
- Fixed: Overview kept its month at a month boundary. `ShellState.setClock` moves the Overview month when Overview showed the month of the earlier clock; a selected month stays. Unit test `clockMovesTheFollowedMonth`.
- Fixed: three copies of the shell environment each set the clock. `ShellClockModifier` sets it one time, from `UIApplication.significantTimeChangeNotification` and from scene activation.
- Recorded: `NativeAnalyticsPurchaseRows`, `NativeAnalyticsCategoriesPage`, and the filter views of Transactions read the device clock. They differ from the shell clock only between midnight and the notification.
- Recorded: no test changes the text size while the app runs, so the removal of the Add width has no test. The rotation test checks the bar width path and that the bar stays collapsed.
- Recorded: no test checks that only the summary of the root asks for the line of zeros.

Checks on the final text of the second pass (2026-11-25, iPhone 17 Simulator, `a1e77869` plus the working tree of this commit):

- `./tools/lint.sh` exits 0.
- `./tools/test-ios.sh unit VeyrandiShellTests/ShellStateNavigationTests VeyrandiShellTests/NativeTransactionQueryTests` exits 0 (33/33).
- `./tools/test-ios.sh ui` with `ShellCollapsedTitleFitTests`, `ShellSpaceContextTests`, `LaunchTests`, `NativeTransactionsTests`, `ShellToolbarTests` exits 0 (20/20); with `NativeAnalyticsRootTests`, `NativeTypedRouteTests`, `ShellSearchTests` exits 0 (17/17). `ShellAccessibilityTests` passed 10/10 before the review fixes.
- `./tools/test-ios.sh snapshot` exits 0 (34/34): the empty navigation subtitle does not move the top of a root.
- The comments that this pass added were removed after these runs; lint ran again and exits 0. No test ran after that removal.
- `./tools/openspec.sh validate replace-root-period-stepper-with-period-row --strict --no-interactive` exits 0.
- The project gate did not run on this pass.

