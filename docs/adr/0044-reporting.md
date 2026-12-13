# 0044. Decisions in Reporting

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Analytics

- A custom range lives in NativeAnalyticsFilter, not in the Week, Month, and Year control. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- NativeAnalyticsWeekComparison exists only when both weeks have exact expense. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- A period that ends after today keeps its future-dated records, so the stepper never reaches an empty report. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- Every covered day or week has a row, so an empty period reads as empty, not as missing. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- The weeks belong to the scope. A custom period can lie outside them, so it has no comparison. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- Today has not ended, so in a period in progress the last whole week ends before today. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- A category that did not change adds nothing to the explanation and has no row. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsReport.swift`)
- A period that has not started keeps its whole range for future-dated records. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsScope.swift`)
- A record in Trash is in no report, so it opens no period. (`Sources/VeyrandiApplication/Reporting/NativeAnalyticsScope.swift`)

### VeyrandiApplication: Record export

- The CSV text starts with the UTF-8 byte order mark that Excel needs to read Cyrillic and accented names. (`Sources/VeyrandiApplication/Data/NativeRecordCSV.swift`)
- Transactions, Shortcuts and monthly spreadsheet deliveries share a UTF-8 CSV format. It uses quoted comma-separated fields, YYYY-MM-DD dates and a decimal point. `EventID` and `ComponentID` link the rows. Each account movement has a signed `Amount`, a `Currency` and a `MovementID`. A transfer has separate principal and fee rows. (`Sources/VeyrandiApplication/Data/NativeRecordCSV.swift`)
- The first movement of a component carries its original amount and currency. Transactions, Shortcuts and spreadsheet files use `ComponentAmount` and `ComponentCurrency`. Settings uses `component_amount` and `component_currency`. A retained deposit has a positive component and a zero movement. A foreign purchase keeps its original price and the account debit. A transfer with two movements has only one principal amount. (`Sources/VeyrandiApplication/Data/NativeRecordCSV.swift`, `Sources/VeyrandiPersistence/Data/NativeRecordCSVEncoder.swift`)
- A single category allocation shares the movement row. For a split, each `classification` row carries its own category, `AllocationID`, `AllocationAmount`, `AllocationCurrency` and `AllocationNote`. Its cash amount stays empty so a sum of `Amount` counts each movement once. (`Sources/VeyrandiApplication/Data/NativeRecordCSV.swift`)
- Settings exports opening balances, movements and allocations for each selected book. Each allocation has a separate `classification` row with a record ID and component ID. Its movement fields stay empty. The app checks each export permission again after the delivery job starts. (`Sources/VeyrandiPersistence/Data/NativeRecordCSVEncoder.swift`, `Sources/VeyrandiUI/Data/NativeDataExportSession.swift`)
- A PDF shows the original amount of a retained deposit or a foreign transaction beside its cash effect. A statement includes only the components and allocations attached to the movements of that account unit. A transfer fee belongs on the statement for the unit that paid it. (`Sources/VeyrandiApplication/Reporting/NativeRecordListing.swift`)
- The app checks the selected book, ledger revision and export permission before rendering and again before releasing record data. The system receives separate bytes for each CSV or PDF share. (`Sources/VeyrandiApplication/Data/NativeSpreadsheetDelivery.swift`, `Sources/VeyrandiUI/RecordsExport/NativePDFDocument.swift`)

### VeyrandiCore: Reports

- Report rows sort by selected date, financial date, recording instant, then event id. An undated event sorts by its financial date. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportEngine.swift`)
- flowTotalsComplete is false when a row that counts as income, expense or refund has no value or no date. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportEngine.swift`)
- An event without the selected date adds no rows. It adds a gap when the query would have selected it. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportEngine.swift`)
- Rows with an unknown value are counted in unknownValueRows. The income, expense and refund totals skip them. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportGrouping.swift`)
- Rows with an unknown cash side are counted in unknownCashRows. The cash totals skip the unknown side. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportGrouping.swift`)
- Group keys sort by calendar order for days, code order for currencies, declaration order for purposes, and id order for references with the absent key first. A report groups by one kind, so keys of different kinds never meet. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportGrouping.swift`)
- averageDailySpending is net spending per elapsed day, from the period start through the earlier of the period end and the cutoff. It is nil when the cutoff is before the period start. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportModels.swift`)
- flowTotalsComplete is true when every income, expense and refund row has a value and a date. Gaps in other rows, such as a missing cash rate, do not clear it. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportModels.swift`)
- A FinancialReportSource selects original * share of a component. The share adds up the row shares over accounts. (`Sources/VeyrandiCore/Domain/Reporting/FinancialReportModels.swift`)
- A neutral movement moves no money. It needs no rate and adds no cash. (`Sources/VeyrandiCore/Domain/Reporting/ReportCashFlow.swift`)
- A component that no selected context claims contributes nothing. It gives no row and no rate gap. (`Sources/VeyrandiCore/Domain/Reporting/ReportRowSelection.swift`)
- A neutral movement moves no money, so no rate converts it. (`Sources/VeyrandiCore/Domain/Reporting/ReportRowSelection.swift`)
- The neutral movement of a retained deposit has no amount. Each unit that it names weighs the same. (`Sources/VeyrandiCore/Domain/Reporting/ReportRowSelection.swift`)
- An apportioned context share is an amount in one currency. It covers only the components of the event in that currency, and the shares of one currency may not exceed those components together. (`Sources/VeyrandiCore/Domain/Reporting/ReportSelectionValidation.swift`)
- The factor of a component is 1 for a full reference. For apportioned shares it is the shares in the component currency over the event components in that currency. It is 0 when no share has that currency. (`Sources/VeyrandiCore/Domain/Reporting/ReportSelectionValidation.swift`)
