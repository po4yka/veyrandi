# 0072. The folder order of VeyrandiUI

Status: Historical. The [current folder order](../architecture/module-contracts.md#direction-inside-each-target)
supersedes the remaining cycles and proposals below.

## Context

The structure check (`deslop-please`, [code quality](../code-quality.md#structure))
treats each folder of `Sources/VeyrandiUI` as a unit. On `main` at `3386b48a7`
it reported one `module-cycle` of 34 folders with 232 ties. A tie is one folder
that uses one or more items of another folder. In a cycle, no folder can be
read, tested, or moved to its own target without the others.

Pull request 118 took the shared design layers (`DesignSystem`, `Charts`,
`Motion`, `Shaders`, `Access`) out of the cycle. This record continues that
work. It sorts each tie into one of three kinds:

- (a) A shared piece in a feature folder: a value, a formatter, a row or a field
  that two or more features use.
- (b) Navigation: a feature opens a screen, a sheet or a route of another
  feature, or reads the route values and state of `Shell`.
- (c) A composition folder (`Shell`, `Chrome`, `Destinations`, `Sheets`,
  `Overview`, `OverviewContent`) that uses a feature. This direction is
  correct when the feature does not use the composition folder back.

| Kind | Ties before | Ties after |
| --- | ---: | ---: |
| (a) shared piece | 95 | 37 |
| (b) navigation | 49 | 43 |
| (c) composition uses a feature | 87 | 68 |
| All | 231 | 148 |

The counts come from the intermediate representation of the tool
(`deslop-please --write-ir`). That count finds 231 of the 232 ties of the tool
before the change and 148 of its 149 ties after it. The tool reports 149 ties
after the change: 144 in a cycle of 24 folders and 5 in a cycle of 3 folders.

## Decisions

### Shared pieces go to small folders below the features

These moves change no type name, view body, or behavior. Each type keeps its
name, as in pull request 118.

| Item | From → to | Reason |
| --- | --- | --- |
| `NativeLedgerSession` | Finance → Ledger | 18 folders read the ledger through it |
| `NativeFinancialDay` and `NativeLedgerSession.financialDay` (out of `NativeAccountList.swift`) | Finance → Ledger | 23 folders convert dates with it; it shared a file with the account list screen |
| `NativeAccountUnitLabel` | Finance → Ledger | 7 folders name an account unit with it |
| `NativeCorrectionSubmission` | Finance → Ledger | Catalog and Import save corrections with it |
| `OverviewChartGeometry` | Overview → Charts | Renderer numbers; it has no dependency |
| `OverviewAmount`, `OverviewPresentation` | Overview → Amounts | 11 folders show money with them |
| `NativeChartReadout` and its previews | Overview → Amounts | A label, an `OverviewAmount` and a caption |
| `LocalizedMoneyInput` | Entry → Amounts | 12 folders parse amount input with it |
| `NativeCurrencyOptions` (out of `NativeCurrencySettings.swift`) | Preferences → Amounts | 5 folders show the currency list with it |
| `NativeOverviewInputText` (out of `NativeOverviewWorkInsightEditor.swift`) | OverviewContent → Amounts | 3 folders format a number for an input field with it |
| `NativeTransactionRow` | Finance → Records | 9 folders show a record row; it uses `SummaryCard` and `Marks`, so it cannot be in `Ledger` |
| `NativeMarkGallery` (`NativeEntityMark+Previews.swift`) | Marks → Calendar | The preview shows calendar tiles, so it belongs above `Calendar` |

`OverviewSectionTitle` and the `DashboardBlockKind` keys stay in `Overview`
(`OverviewSectionTitle.swift`). The `NativeOverviewSnapshot` helpers stay in
`Overview` (`NativeOverviewSummaryProjection.swift`).

### The order of the folders outside the cycle

Each folder uses only folders in its own row or in the rows below it. One
exception: `Import` also uses `Capture`, which is in the small cycle.

| Layer | Folders |
| --- | --- |
| Features outside the cycle | `Converter`, `Data`, `Import`, `Longevity`, `Sync` |
| Record row | `Records` |
| Amounts | `Amounts` |
| Figures and marks | `SummaryCard`, `Marks` |
| Ledger | `Ledger` |
| Design | `DesignSystem`, `Charts`, `Motion`, `Shaders`, `Access` |

`Ledger` must stay below `SummaryCard`, because the summary sentences format
dates with `NativeFinancialDay`. `Ledger` and `Amounts` hold no screen. Put a
screen or a feature session in its feature folder, not in these folders.

### Shared pieces that stay with their owner

These 25 ties have no screen name, but the owner folder is the correct home.
The owner is in the cycle only through navigation or state:

| Pieces | Ties | Why they stay |
| --- | ---: | --- |
| `NativeRetainedNameInput`, `NativeShowAmountsButton`, `AppLock*` in `Privacy` | 7 | Privacy rules. `Privacy` is in the cycle only because the privacy cover reads `ShellState` |
| `NativeAIUsageText`, `NativeAIRetentionNote` in `AI`; `NativeDataPath` in `Analysis` | 3 | They form the small cycle with `Capture`; see the seams |
| `NativeLifeAmountField`, `NativeLifeFormat`, `NativeLifeMoneyRow` in `Life` | 3 | Life-time money; `Plans` and `Purchases` also read `NativeLifeSession` |
| `NativePlanText`, `NativePlanAmount`, `NativePlanEntryContext`, `NativePurchaseEntrySeed` in `Plans` | 3 | Plan values that only plans define |
| `NativeSetupGuides`, `NativeManualRateSummary` in `Preferences` | 2 | Settings pieces |
| `NativeCalendarWeekStart` in `Calendar` | 1 | The first weekday of the calendar grid |
| `NativeFigureAmount`, `NativeLocationLevel`, `NativeEntryLocationRow` | 3 | Each has one user |
| `NativePurchaseCatalog`, `NativeMonthReportInput`, `NativeUpcomingReminderSettings` | 3 | Each has one user |

Five more ties embed the content of one feature in another feature:
`Finance` shows the capital facts of a reviewed command, `Catalog` shows
`NativeReviewedCommandContent`, and `Places` and `Plans` read
`NativeAnalyticsSession` and `NativeEntrySession`.

Seven ties go from a feature back into a composition folder through one piece:
`Analytics` → `Chrome` (`RootPeriodRow`), `Entry` → `Shell`
(`NativeReadableColumn`), `Entry` → `OverviewContent`
(`NativeOverviewEntryContext`, which reads the overview content session),
`Finance` → `Overview` (`NativeAccountBalance`, `NativeNetWorthHistoryText`),
`Planning` → `OverviewContent` (`NativeOverviewTripCard`), and `Purchases` and
`Story` → `Overview` (`NativeOverviewSourceRecords`, which builds a
`ShellRoute`).

## Navigation map and proposed seams

This part is a proposal. The owner decides each seam. No code implements it.

| Shape | Ties | Examples |
| --- | ---: | --- |
| B1. A feature reads the route values or the state of `Shell` | 14 | 11 features name `ShellRoute` or `RootDestination`; `Privacy`, `Story`, `WhatsNew`, `SystemSurfaces` and `Analytics` read `ShellState` |
| B2. A feature opens or embeds a screen of a sibling | 19 | `Analytics` → `NativePurchasePatternsPage`; `Preferences` → `NativeEarningBasisPage`; `Planning` → `NativeCalendarPage`; `Analysis` embeds the `Capture` dock |
| B3. A sheet or a form that many places show | 10 | `NativeSubscriptionForm` and `SubscriptionEditorRoute`; `NativeOccurrenceSheet`; `NativeCatalogEditor`; `NativeCurrencyRateEditor`; `AddSheet` |
| C. A composition folder uses a feature | 68 | `Shell` → each feature page; `Destinations` → 29 `Planning` items |

Shape C is the correct direction. It stays when B1, B2 and B3 are gone.

### B1: route values below the features

Move `ShellRoute.swift`, `RootDestination.swift` and `OverviewRoute.swift` to
a `Routes` folder. Their cases carry only `UUID`, `FinancialDate` and small
enums, so the move needs no change of a case. `ShellRouteView`, which builds the
screen for each route, and `ShellState` stay in `Shell`. For each reader of
`ShellState`, give the one value that it needs through the environment or an
initializer.

- Effect: the route move alone removes about 9 ties. When `Privacy` and
  `WhatsNew` stop reading `ShellState`, these two folders leave the cycle and
  11 ties go.
- Cost: low. It is a file move and about 5 changed readers of `ShellState`. A
  reader change is a view change; check the privacy cover on a device.

### B2: links to a sibling go through a route

A feature appends a `ShellRoute` value and does not build the view of the
sibling. `ShellRouteView` builds it. Embedded pieces, such as the `Capture`
dock in `Analysis`, become a view parameter that the composition folder fills.

- Effect: up to 19 ties. Each link moves one tie from the feature to `Shell`.
- Cost: medium. Each link needs a route case and a change of the navigation
  code. The same screen must open with the same stack, so each link needs a UI
  test or a recorded manual check.

### B3: one presenter for shared sheets

A feature sets a sheet value (the existing `ShellSheet` or a new case) and a
composition folder presents the sheet.

- Effect: up to 10 ties.
- Cost: high. A sheet that moves to a different presenter can change its
  detents, its focus return and its stacking on iPad. Do this only for the
  sheets that open from three or more places (`NativeSubscriptionForm`,
  `NativeOccurrenceSheet`, `NativeCatalogEditor`).

### What remains after the seams

Without the 43 navigation ties, 18 folders stay in one cycle with 80 ties. The
cause is the seven back references and the five embedded contents above, and
`Overview` and `OverviewContent`, which compose the dashboard and also own the
net worth and trip features. A full break needs a decision about these two
folders: split the dashboard composition from the features that it shows.

## Consequences

- `config/deslop-please.allow` replaces the one `VeyrandiUI` `module-cycle`
  entry with two shorter entries, and the three `field-leak` entries of
  `NativeLedgerSession` change their folder from `Finance` to `Ledger`. No new
  finding is added.
- A new shared piece goes to `Ledger`, `Amounts` or `Records` only when it has
  no screen and no feature session, and when two or more features use it.
