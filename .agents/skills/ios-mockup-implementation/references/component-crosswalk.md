# Component crosswalk

This table connects mockup elements to the native views that already implement them. Before
you build a view, look for its mockup element here and reuse or extend the native view. Find
the mockup code with the source map in
[render check](../../ios-html-mockup/references/render-check.md#read-a-large-mockup); a
region name below is a banner title in that map.

When a change adds a reusable native view for a mockup element, add a row in the same change.
`tools/tests/test_component_crosswalk.py` checks that each named symbol is declared in its file.

| Mockup element (root-screens.html) | Native symbol | File | Notes |
| --- | --- | --- | --- |
| Five-tab bar, region "tab bar" (`.tabbar`) and the iPad sidebar | `AppShell` | `Sources/VeyrandiUI/Shell/AppShell.swift` | One `TabView` with `.sidebarAdaptable`; system Liquid Glass. Do not rebuild the CSS bar. |
| Navigation stack of a root and its pushed pages (`PAGES`) | `DestinationStack` | `Sources/VeyrandiUI/Shell/DestinationStack.swift` | A pushed page is a route in the shell state, not a CSS page. |
| System large title and root chrome | `RootChrome` | `Sources/VeyrandiUI/Chrome/RootChrome.swift` | Applies the large title and root toolbar. |
| Root space header (`.spacebtn`, `data-action="space"`) | `NativeRootHeader` | `Sources/VeyrandiUI/Chrome/RootChrome.swift` | Native Section header for List roots; natural header in Overview. Keeps app-provided content independent of Menu visibility during Transactions Search. |
| Space menu under the title | `SpaceMenu` | `Sources/VeyrandiUI/Chrome/SpaceMenu.swift` | |
| Root toolbar (`.tb glass`) | `RootToolbar` | `Sources/VeyrandiUI/Chrome/RootToolbar.swift` | Avatar, context item, More, Add, and the plain collapsed space subtitle. |
| Space avatar (`.tb glass avatar`) | `SpaceAvatarButton` | `Sources/VeyrandiUI/Chrome/SpaceAvatarButton.swift` | Draws `SpaceMonogram`. |
| Space monogram disc | `SpaceMonogram` | `Sources/VeyrandiUI/Chrome/SpaceMonogram.swift` | The mockup's uppercased monogram is a known defect. |
| Add button (`.tb add`, `data-action="add"`) | `AddButton` | `Sources/VeyrandiUI/Chrome/AddButton.swift` | |
| Context item of a root toolbar | `ContextItem` | `Sources/VeyrandiUI/Chrome/ContextItem.swift` | |
| More menu (`data-action="more"`), region "Anchored menus" | `MoreMenu` | `Sources/VeyrandiUI/Chrome/MoreMenu.swift` | A native `Menu`; only working commands. |
| Sheet frame, region "sheets" | `SheetScaffold` | `Sources/VeyrandiUI/Sheets/SheetScaffold.swift` | Inline title and the system Close control. |
| Add chooser and entry flow | `AddSheet` | `Sources/VeyrandiUI/Sheets/AddSheet.swift` | Native entry methods, recent records, retained drafts, editable form and saved confirmation. |
| Add and transaction Edit presentation | `NativeAddSheetPresentation` | `Sources/VeyrandiUI/Sheets/NativeAddSheetPresentation.swift` | One native page-sheet owner; ordinary chooser starts at medium, forms use large, and unsaved forms prevent interactive dismissal. |
| Settings by scope | `SettingsSheet` | `Sources/VeyrandiUI/Sheets/SettingsSheet.swift` | Only the Hide amounts row works now. |
| Categories and tags, create/edit/archive and reorder | `NativeCatalogList` | `Sources/VeyrandiUI/Catalog/NativeCatalogList.swift` | Durable scoped catalog with reviewed commands; category order is shared with entry. |
| Payees and ranked rules | `NativePayeeRuleList` | `Sources/VeyrandiUI/Catalog/NativePayeeRuleList.swift` | Scoped payee and rule lists; reviewed creation, correction, archive and restore. |
| Rule conditions and actions | `NativeRuleEditor` | `Sources/VeyrandiUI/Catalog/NativeRuleEditor.swift` | Retains each condition and previews the exact command before Save. |
| Rule suggestions in manual entry | `NativeEntryCatalogFields` | `Sources/VeyrandiUI/Entry/NativeEntryCatalogFields.swift` | Explicit rule or manual choice; accepted history stays unchanged. |
| Tag choices in entry and rule forms | `NativeCatalogTagSelection` | `Sources/VeyrandiUI/Catalog/NativeCatalogTagSelection.swift` | Reuses scoped tag identities and retains selected archived values for correction. |
| Goal target and cash assignment input completion | `NativeGoalInputActions` | `Sources/VeyrandiUI/Planning/NativeGoalInputActions.swift` | Shared native Done and Save actions; adaptive layout retains each editor's existing save authority. |
| Hidden amounts (`••••`) | `amountsHidden` | `Sources/VeyrandiUI/Privacy/AmountsHidden.swift` | The environment value; spoken text is hidden too. |
| App cover when the scene is not active | `PrivacyCover` | `Sources/VeyrandiUI/Privacy/PrivacyCover.swift` | App name only (DESIGN.md section 12). |
| Root with no data | `RootEmptyState` | `Sources/VeyrandiUI/Destinations/RootEmptyState.swift` | |
| Overview lead sheet, region "lead sheet" | `DifferenceCard` | `Sources/VeyrandiUI/SummaryCard/DifferenceCard.swift` | Hero and sentence; `difference-card.html` is its catalog. |
| Hero figure (Geist) | `HeroFigure` | `Sources/VeyrandiUI/SummaryCard/HeroFigure.swift` | |
| Summary sentence card | `SummarySentence` | `Sources/VeyrandiUI/SummaryCard/SummarySentence.swift` | At most one chip. |
| Chip in a sentence, region "the chip" | `SummaryChip` | `Sources/VeyrandiUI/SummaryCard/SummaryChip.swift` | Not a control. |
| Ask AI page | `AskAIPage` | `Sources/VeyrandiUI/Destinations/AskAIPage.swift` | Refusal-only until analysis exists. |
| Ask AI processing artwork | `ThinkingOrb` | `Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrb.swift` | Decorative; always with a readable status. |
| Processing status (`.orb-status`) | `ThinkingOrbStatusRow` | `Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrbStatusRow.swift` | |
| `--font-display` text | `VeyrandiTypography` | `Sources/VeyrandiUI/VeyrandiTypography.swift` | Hero figures and summary sentences only. |
| Overview content and period control | `NativeOverviewScreen` | `Sources/VeyrandiUI/Overview/NativeOverviewScreen.swift` | Exact projection from one read generation; adaptive tile groups and stable account, rate, and customization sheets. |
| Example data label and exit | `NativeOverviewDemoBanner` | `App/NativeFirstLaunchView.swift` | Mounted by `NativeAppView`; native Disclosure at accessibility sizes. The separate example store uses an explicit reference date. |
| Overview lead, chart mode, and summary actions | `NativeOverviewCashFlow` | `Sources/VeyrandiUI/Overview/NativeOverviewCashFlow.swift` | Hosts `DifferenceCard`; routes detail, day/Flow lists, category sources, and conversion review. |
| Overview daily chart and selection | `NativeOverviewDailyChart` | `Sources/VeyrandiUI/Overview/NativeOverviewDailyChart.swift` | Swift Charts with exact day readouts and source navigation. |
| Overview day list and Week detail | `NativeOverviewDaysList` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Month or week scope; day selection and accepted event IDs route to `NativeOverviewSourceRecords`. |
| Overview pooled Flow chart | `NativeOverviewFlowChart` | `Sources/VeyrandiUI/Overview/NativeOverviewFlowChart.swift` | Exact totals; accessible list for negative or incomplete groups. |
| Cash flow report | `NativeOverviewCashFlowDetail` | `Sources/VeyrandiUI/Overview/NativeOverviewCashFlowDetail.swift` | Reuses the chart component and remembered mode with exact totals. |
| Cash flow exact list | `NativeOverviewCashFlowList` | `Sources/VeyrandiUI/Overview/NativeOverviewCashFlowList.swift` | Exact totals and category source rows; recorded operations open `NativeOverviewSourceRecords`. |
| Overview source records | `NativeOverviewSourceRecords` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Accepted event IDs open `NativeTransactionDetail` in the current space. |
| Six Overview tiles | `NativeOverviewTile` | `Sources/VeyrandiUI/Overview/NativeOverviewTile.swift` | Independent block identities. Week opens days; Top spending opens categories; Net worth opens history; Assets/Liabilities open positions; goal opens `NativeGoalDetail`. |
| Overview asset and liability sources | `NativeOverviewPositions` | `Sources/VeyrandiUI/Overview/NativeOverviewCapitalDetail.swift` | Source IDs route to `NativeAccountDetail`, `NativeDebtDetail`, or `NativeInvestmentDetail`. |
| Overview net-worth history | `NativeOverviewCapitalHistory` | `Sources/VeyrandiUI/Overview/NativeOverviewCapitalDetail.swift` | Dated accepted values and qualified cash-flow/valuation components. |
| Overview Accounts section | `NativeOverviewAccounts` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Reuses `NativeAccountRow`; opens `NativeAccountList` or `ShellRoute.accountUnit`. Add requests the root's `NativeSetupView` sheet. |
| Overview Upcoming section | `NativeOverviewUpcomingSection` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Preview of three items and qualified scheduled totals; opens the full upcoming list. |
| Overview Upcoming list | `NativeOverviewUpcomingList` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Keeps scheduled subscriptions separate from future accepted records. |
| Overview Upcoming item | `NativeOverviewUpcomingRow` | `Sources/VeyrandiUI/Overview/NativeOverviewSources.swift` | Owner IDs open `NativeSubscriptionDetail` or `NativeTransactionDetail`; preserves amount qualification. |
| Overview Categories section and detail | `NativeOverviewCategories` | `Sources/VeyrandiUI/Overview/NativeOverviewCategories.swift` | Month or week shares; full list and category event IDs open source records. |
| Overview category share strip | `NativeOverviewShareStrip` | `Sources/VeyrandiUI/Overview/NativeOverviewCategories.swift` | Exact apportioned shares; stable category identity colors. |
| Customize Overview | `NativeOverviewCustomization` | `Sources/VeyrandiUI/Overview/NativeOverviewCustomization.swift` | Cancel/Done draft, drag, menus, and revision checks through the scoped content session. |
| Optional Overview blocks | `NativeOverviewOptionalSection` | `Sources/VeyrandiUI/Overview/NativeOverviewCapitalDetail.swift` | Routes saved budgets, subscriptions, and debts to their native owners; plans open Planning. |
| Trip and event cards | `NativeOverviewTripsSection` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift` | Opens the trip list or first active trip; creation opens `NativeOverviewTripEditor`. |
| Trip and event list | `NativeOverviewTripsList` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift` | Active and closed scoped contexts open `NativeOverviewTripDetail`. |
| Trip and event detail | `NativeOverviewTripDetail` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripDetail.swift` | Accepted linked records, actual cost, edit, and close/reopen actions. |
| Trip and event editor | `NativeOverviewTripEditor` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripEditor.swift` | Scoped noncash inputs and accepted record links saved through the content session. |
| Work-equivalent insight | `NativeOverviewInsightSection` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewInsightSection.swift` | Explicit price, net pay, hours, and period; opens detail or the creation editor. |
| Work-equivalent detail | `NativeOverviewWorkInsightDetail` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewInsightSection.swift` | Calculation basis, edit, and reviewed removal of saved inputs. |
| Work-equivalent editor | `NativeOverviewWorkInsightEditor` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewWorkInsightEditor.swift` | Saves explicit inputs through the scoped content session; no ledger movement. |
| Long selected account name | `NativeAccountUnitPicker` | `Sources/VeyrandiUI/Entry/NativeAccountUnitPicker.swift` | Wrapping native Menu label; native Picker options keep the current scoped account and currency. |
| Toolbar symbol ink | `NativeToolbarInkSymbol` | `Sources/VeyrandiUI/Chrome/NativeToolbarInkSymbol.swift` | Resolves palette, appearance and scale before native toolbar rendering. |
| Template list, editor and reuse | `NativeTemplateList` / `NativeTemplateFields` / `NativeEntryTemplateContext` | `Sources/VeyrandiUI/Catalog/NativeTemplateList.swift` | Reviewed durable template; existing entry form opens an unsaved draft with explicit original currency. |
| Settings scope groups and preference pages | `SettingsSheet` / `NativeSettingsPage` / `NativeEntrySettings` | `Sources/VeyrandiUI/Sheets/SettingsSheet.swift` | Current space, person here and person across spaces; independent preference saves. |
| Chart axis steps and gridlines (`netWorthChart`, `recAcctHistoryBlock` ticks) | `NativeChartGeometry` | `Sources/VeyrandiUI/Charts/NativeChartGeometry.swift` | Renderer numbers only: 1-2-2.5-5 steps, line runs at missing values, elapsed share. |
| Share track (`shareTrack`, `capShareTrack`) | `NativeShareTrack` | `Sources/VeyrandiUI/Charts/NativeChartStyle.swift` | Ink on the neutral track; dashed when missing; track only when hidden. |
| Planned stripes (`svHatch`, `SC_HATCH`, `BB_HATCH`) | `NativePlannedStripes` | `Sources/VeyrandiUI/Charts/NativeChartStyle.swift` | One 135 degree pattern in the series color; `paint` gives an `ImagePaint` for a mark. |
| Chart readout (`cashReadout`, `scRead`) | `NativeChartReadout` | `Sources/VeyrandiUI/Charts/NativeChartReadout.swift` | Small label, large value, dates, parts; read before the plot. |
| Trend line of one measure (`netWorthChart`, `ovLiabilitiesTile` line, `recAcctHistoryBlock`) | `NativeTrendLineChart` | `Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift` | Neutral earlier periods, tinted current period with an end dot, breaks at missing values, tap selection, audio graph. |
| Budget pace chart with readout and state text (`paceChart`) | `NativeBudgetPaceChart` | `Sources/VeyrandiUI/Planning/NativeBudgetPaceChart.swift` | Cumulative step line, limit rule at the period capacity, today rule, negative part above the limit; no even-pace line (domain basis undefined). Identifiers `native.chart.budgetPace.readout` and `.plot`. |
| Budget pace section with period stepper and days list (`budPace`, `budPeriodNav`) | `NativeBudgetPaceSection` | `Sources/VeyrandiUI/Planning/NativeBudgetPaceSection.swift` | Expense-limit budgets only; loads the pace off the main actor; Show days as a list is the list equivalent and pushes the typed route `budgetDays` (budget, period, and root), whose page `NativeBudgetPaceDaysPage` loads the pace again. |
| Envelope bar on a budget row (`mini`) | `NativeBudgetBar` | `Sources/VeyrandiUI/Planning/NativeBudgetBar.swift` | 8 pt, category color or ink, over segment after a 2 pt gap, dashed track when incomplete; decorative. |
| Budget row status column (widgets.html `envRow`) | `NativeBudgetRowLabel` | `Sources/VeyrandiUI/Planning/NativeBudgetBar.swift` | Name, bar, and the left or over status, combined into the row label that the row identifier `native.budget.row.<uuid>` exposes. |
| Budget rows of the Overview Budget block (widgets.html `envRow` on the Overview) | `NativeOverviewBudgetRows` | `Sources/VeyrandiUI/Overview/NativeOverviewBudgetRows.swift` | The same row label as Planning; the shares come from the shared `budgetBars` loader in `Planning/NativeBudgetBarLoading.swift`, keyed on the read basis and the day. |
| Subscription costs row (`stCell('Subscription costs')`, action `sub-costs`) | `NativeSubscriptionCostsLink` | `Sources/VeyrandiUI/Planning/NativeSubscriptionCostsLink.swift` | Shown only when a subscription exists; identifier `native.subscription.costs`; pushes the typed route `subscriptionCosts` with the root of its stack. |
| Net worth history line with marks (`netWorthChart`, `capitalHistory`) | `NativeNetWorthHistoryChart` | `Sources/VeyrandiUI/Overview/NativeNetWorthHistoryChart.swift` | Kit trend line over the six month ends and today; selection shared with the Snapshots list; compact currency gridlines. |
| History range control (`capitalRanges`) | `NativeNetWorthRangeControl` | `Sources/VeyrandiUI/Overview/NativeNetWorthHistoryControls.swift` | Recent months or All; offered only when the recent range has at least three complete points and the history has more. |
| History readout (`rline`) | `NativeNetWorthHistoryReadout` | `Sources/VeyrandiUI/Overview/NativeNetWorthHistoryReadout.swift` | Range dates and change, or the selected date, value, and change; unavailable across an incomplete snapshot. |
| Snapshots list and snapshot detail (`capitalSnapshotList`, `snapshotSheet`) | `NativeNetWorthSnapshotsSection` | `Sources/VeyrandiUI/Overview/NativeNetWorthSnapshots.swift` | Inline section; a row selects the mark and pushes the Overview route `capitalSnapshot` (the day), which `OverviewRouteView` resolves from the published result. |
| Assets and liabilities balance bar (`balanceBar`) | `NativeCapitalBalanceBar` | `Sources/VeyrandiUI/Overview/NativeCapitalBalanceBar.swift` | 12 pt bar with the net worth ink part and the outlined liabilities end; no hatched converted part. |
| Net worth tile columns (`ovGrowthTile`, `ovGrowthMonths`) | `NativeNetWorthTileColumns` | `Sources/VeyrandiUI/Overview/NativeCapitalTileCharts.swift` | One scale through zero, losses below the zero line, dashed track for a missing month. |
| Liabilities tile line (`ovLiabilitiesTile`) | `NativeLiabilitiesTileLine` | `Sources/VeyrandiUI/Overview/NativeCapitalTileCharts.swift` | Compact kit trend line; today is the current period. |
| Account balance history section (`recAcctHistoryBlock`) | `NativeBalanceHistorySection` | `Sources/VeyrandiUI/Finance/NativeBalanceHistorySection.swift` | Daily balance line with the Opening, Lowest, and Latest rows; shown in a window at least 1100 pt wide (`nativeWindowWidth`). |
| Work-equivalent hours bar (`anFactBar`, `anLaptopBar`) | `NativeOverviewHoursBar` | `Sources/VeyrandiUI/OverviewContent/NativeOverviewHoursBar.swift` | Kit share track with the end labels 0 and the paid hours; empty track when unavailable or hidden. |
| 12-month radial plan (`scRadar`, `scPt`, `scPath`) | `NativeRadialPlanChart` | `Sources/VeyrandiUI/Planning/NativeRadialPlanChart.swift` | Canvas rings and spokes with 44 pt label buttons in an overlay; the area and points animate on the settle curve; one chart descriptor. |
| Subscription costs page (`scPageBody`, `scIncomplete`) | `NativeSubscriptionCostsPage` | `Sources/VeyrandiUI/Planning/NativeSubscriptionCostsPage.swift` | Loads the plan off the main actor; mode and selections are view state; reached from Planning and the Overview Subscriptions block through the typed route `subscriptionCosts`, and the subscriptions it lists push `subscription` routes in the same stack. |
| Plan readout (`scRead`) | `NativeSubscriptionPlanReadout` | `Sources/VeyrandiUI/Planning/NativeSubscriptionPlanReadout.swift` | Kit readout: average month, then the selected month or subscription. |
| Rows by subscription with share tracks (`scPageBody` rows) | `NativeSubscriptionPlanRows` | `Sources/VeyrandiUI/Planning/NativeSubscriptionPlanRows.swift` | Whole-percent shares by largest remainder; names only when hidden; other currencies listed outside the plot. |
| Price history step line (`swPriceChart`) | `NativeSubscriptionPriceHistorySection` | `Sources/VeyrandiUI/Planning/NativeSubscriptionPriceHistory.swift` | Step line in the ink, dashed after today, every step labeled; absent for hidden amounts. |
| Renewal calendar tiles (`svCalendar`) | `NativeRenewalCalendar` | `Sources/VeyrandiUI/Planning/NativeRenewalCalendar.swift` | 12 tile buttons with month, whole amount, and charge dots; a tile selects the month in the plan. |
| Charge stream rows (`svStream`, `sv-chg`) | `NativeChargeStream` | `Sources/VeyrandiUI/Planning/NativeChargeStream.swift` | One chart per subscription: striped planned span, a point per charge, an arrow symbol with the new price at a change. |
| Share of the month rows (`svShare`) | `NativeSubscriptionMonthShareRows` | `Sources/VeyrandiUI/Planning/NativeSubscriptionMonthShareRows.swift` | Planned average month over the recorded expense and income of the month of today; a row is absent without a base. |
| What-if bars and switches (`svWhatIf`) | `NativeSubscriptionWhatIfResult` | `Sources/VeyrandiUI/Planning/NativeSubscriptionWhatIf.swift` | Filled current bar, outlined what-if bar, saving in 12 months and a month; view state only. |
| Comparison with the last 12 months (`svCompare`) | `none` | `none` | Deferred: the ledger persists no subscription actual links; see the native-charts spec. |
| Months by type (`svByType`) | `none` | `none` | Out of scope: the native subscription record stores no type. |

Mockup elements with no row have no native view yet: rows, lists, charts, cards, entry forms,
calendars, and widgets. Build them in the change that needs them, and add their rows.
