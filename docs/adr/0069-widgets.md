# 0069. Decisions in Widgets

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### Budget pace

- The main budget widget counts planned payments on their due day. It spreads the remaining spending by day to draw the even pace (owner decision 2026-11-09). (`Widgets/BudgetWidget.swift`)

### Hidden mode

- `BudgetFacts.isOver` is false in hidden mode. The over status would reveal a value, so a hidden budget is never over. (`Widgets/BudgetWidget.swift`)
- `BudgetWidget` draws no pace chart in hidden mode. An empty chart area would read as a value. (`Widgets/BudgetWidget.swift`)
- The caption of Net worth holds the change since the previous month. The change is an amount, so hidden mode drops it. (`Widgets/NetWorthWidget.swift`)
- `facts(_:)` drops the change in hidden mode, because the change is an amount. (`Widgets/NetWorthWidget.swift`)
- A count is not an amount. A count answer stays visible in hidden mode. (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- A hidden snapshot has no category rows. The answer does not say which categories have spending. (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- The hidden mask of an amount shows no "≈". (`Widgets/Shared/SystemSurfaceText.swift`)
- A day count is not an amount, so `days(_:)` keeps it in hidden mode. (`Widgets/TripWidget.swift`)
- Hidden mode drops the caption part that holds an amount. (`Widgets/TripWidget.swift`)

### Liquid Glass layout

- The legend does not fit one line of the 140-point column. The income key takes its own line. (`Widgets/CashFlowWidget.swift`)

### Larger text

- `SurfaceFittedRows` measures the rows only above the Large text size. At Large and below, the rows use a part of the content margins, so a measurement would remove a row that the design shows. (`Widgets/SurfaceParts.swift`)

### Live Activity

- The host app projects the trip content for privacy before it submits it to the Live Activity. (`Widgets/Shared/TripActivityAttributes.swift`)

### Money display

- Net category spending is negative when refunds are larger than spending. The answer says that refunds exceed spending instead of "spent −€20". (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- A nil amount gives the hidden mask: the currency in locale order and four dots, with no sign. A hyphen-minus becomes U+2212. (`Widgets/Shared/SystemSurfaceText.swift`)
- A value that rounds to zero shows no sign. A small negative amount never reads as "−€0". (`Widgets/Shared/SystemSurfaceText.swift`)
- An estimated amount starts with "≈" and a no-break space. (`Widgets/Shared/SystemSurfaceText.swift`)
- `plotted` is a Double for chart coordinates only. Text always uses the exact amount. (`Widgets/SurfaceCharts.swift`)

### System surfaces

- `AddEntryControl` is the only interactive surface. It opens entry in the host app, which fills in the current space. It writes nothing. (`Widgets/AddEntryControl.swift`)
- Reading a product font first registers the bundled Allo faces in the widget process. A face that is not available falls back to the system font. (`Widgets/Shared/SystemSurfaceFigure.swift`)
- Only the host app writes the snapshot. Extensions and intents never write it. (`Widgets/Shared/SystemSurfaceSnapshotReader.swift`)
- `containerURL()` returns nil when the build has no App Group entitlement, for example an unsigned build. (`Widgets/Shared/SystemSurfaceSnapshotReader.swift`)
- A month with no spending in a category is an answer, not missing data. `Sentence.nothing` marks it. (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- `today(_:now:)` uses the time zone of the snapshot, not the time zone of the device. (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- The snapshot can be older than today. `nextDue` skips an occurrence that has passed, because it is not the answer to "When is rent due?". (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- The amount is that of the snapshot day, which the range names. The days left count from today, because the snapshot can be older than the question. (`Widgets/Shared/SystemSurfaceSnippetView.swift`)
- Surfaces follow the language that the person chose in the app, not the language of the extension process. Every lookup sets the locale. The `SystemSurfaces` string table is compiled into the app and the widget extension, so the main bundle of each process holds it. (`Widgets/Shared/SystemSurfaceText.swift`)
- `spokenDayMonth` uses the genitive month in Russian, as in "с 31 августа". (`Widgets/Shared/SystemSurfaceText.swift`)
- `slots` is the number of points on the full x domain. A partial series then ends at today. (`Widgets/SurfaceCharts.swift`)
- A ready page never has the `locked` disclosure, because a locked snapshot has no content. (`Widgets/SurfaceChrome.swift`)
- Day counts use the financial day of the entry, not the snapshot day. (`Widgets/SurfaceChrome.swift`)
- `isSensitive` is the same on each surface. Today View shows a Home Screen widget on a locked device, and an inner false value must not cancel the mark of the root. (`Widgets/SurfaceChrome.swift`)
- The values are those of the snapshot day. An entry of a later day names that day and never calls old values "Today". (`Widgets/SurfaceChrome.swift`)
- Every choice list comes from the snapshot that the host app wrote. A locked or unavailable snapshot offers nothing, so a widget keeps its defaults. An empty choice means the default. (`Widgets/SurfaceConfiguration.swift`)
- WidgetKit can retain a `SurfaceEntry` after the app withdraws access. The entry holds only a day and a selection, not figures. (`Widgets/SurfaceTimeline.swift`)
- The timeline has the current entry and one entry at each of the next two local midnights. Day counts and the stale caption stay true. The view reads the most recent snapshot when WidgetKit renders each entry. The extension never calculates or invents a value. (`Widgets/SurfaceTimeline.swift`)
- The timeline policy is `.atEnd`. The system asks for new entries at the last midnight, so day counts stay true when the app is not opened for days. (`Widgets/SurfaceTimeline.swift`)
- The hero styles the digit runs of the localized phrase, not a fixed digit-then-word layout. This keeps the Russian word order. (`Widgets/TripWidget.swift`)
- The snapshot total covers the items of the snapshot day. A later entry lists fewer items, so `currentTotal` is nil for a stale page. (`Widgets/UpcomingWidget.swift`)
