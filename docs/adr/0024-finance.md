# 0024. Decisions in Finance

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Accessibility

- A scroll view is its own accessibility container, so the combine of the row would drop the amount. The row uses an explicit label. (`Sources/VeyrandiUI/Finance/NativeAccountList.swift`)
- Every new notice text, also an equal one, changes token. VoiceOver then hears each post. (`Sources/VeyrandiUI/RecordUndo/NativeRecordUndoNotice.swift`)
- The stack under a sheet shows the same banner. claimAnnouncement is true one time per notice text, so only one banner speaks. (`Sources/VeyrandiUI/RecordUndo/NativeRecordUndoNotice.swift`)
- A scroll view is its own accessibility container, so the combine of the row would drop the amount. The row uses an accessibility representation. (`Sources/VeyrandiUI/Records/NativeTransactionRow.swift`)

### VeyrandiUI: Amount filter

- Amount bounds use the chosen currency, then the currency of an applied bound, then the first currency of the space. A record never converts, and an applied bound keeps its currency. (`Sources/VeyrandiUI/Finance/NativeTransactionFilters.swift`)
- Amount bounds are original amounts of one currency. A record in another currency never matches, because the query does no conversion. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionQuery.swift`)

### VeyrandiUI: Amount search

- An unsigned lookup finds either original side of a movement. A signed lookup keeps the movement direction. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionQuery.swift`)
- A currency symbol with letters, such as kr, is not search text. isAmountText takes the symbols of the book in the locale. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionQuery.swift`)

### VeyrandiUI: Balance history

- The plot is built once per history and figure renderer, off the main actor. Spoken text is built once per distinct balance. (`Sources/VeyrandiUI/Finance/NativeBalanceHistoryText.swift`)
- The level line has no amount axis. Without an axis, a scale from the lowest to the highest balance would make a small record look large. The scale is thus at least 10 percent of the largest balance. (`Sources/VeyrandiUI/Finance/NativeBalanceLevel.swift`)
- A day is a slot, and a balance changes in the middle of its slot. A record on the day that the account opens thus also bends the line. (`Sources/VeyrandiUI/Finance/NativeBalanceLevel.swift`)

### VeyrandiUI: Balance history layout

- The balance history is the hero of the account page in each window width (design default of 23 December 2026). It replaces the section that showed only from a window width of 1100 pt (owner decision of 15 October 2026). (`Sources/VeyrandiUI/Finance/NativeBalanceHistorySection.swift`)

### VeyrandiUI: Batch edit

- The write must change the records that the review lists, not a set that formed later. The sheet throws a conflict when the sets differ. (`Sources/VeyrandiUI/Finance/NativeRecordBatchEditSheet.swift`)
- A trip link lives with the trip. The trip level saves one Overview change instead of a ledger command. (`Sources/VeyrandiUI/Finance/NativeRecordBatchEditSheet.swift`)

### VeyrandiUI: Command acceptance

- A failed acknowledgement is not proof of a failed save. The session resolves the original receipt first. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)

### VeyrandiUI: Deposits

- A return or a retention keeps its purpose, deposit, account and currency when it is corrected. (`Sources/VeyrandiUI/Finance/NativeTransactionDetail.swift`)
- A retained deposit has one movement of zero. No money moves, so the row shows no direction. (`Sources/VeyrandiUI/Records/NativeTransactionRow.swift`)

### VeyrandiUI: Example data

- NativeFinancialDay.current uses the reference day of the example data when one is set. (`Sources/VeyrandiUI/Ledger/NativeFinancialDay.swift`)
- A reviewed command must be saved on its cutoff day, and the example data has a fixed day. instant therefore always falls on the day that current returns. (`Sources/VeyrandiUI/Ledger/NativeFinancialDay.swift`)

### VeyrandiUI: Export files

- CSV and PDF shares use generic, localized file names. Account names and record notes stay out of share previews and file names. The system receives the bytes directly, so concurrent shares have no common temporary path. (`Sources/VeyrandiUI/RecordsExport/NativePDFDocument.swift`)

### VeyrandiUI: Hidden amounts

- Hidden amounts share no statement. The statement is built only when the person shares it. (`Sources/VeyrandiUI/Finance/NativeAccountList.swift`)
- While amounts are hidden, the amount field shows only what the person types now. The stored amount stays. (`Sources/VeyrandiUI/Finance/NativeRecordAmountForm.swift`)
- While amounts are hidden, a field shows only what the person types while it has focus. (`Sources/VeyrandiUI/Finance/NativeRecordRefundForm.swift`)
- While amounts are hidden, a field shows only what the person types while it has focus. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)
- Hidden mode must not disclose amounts through the result set or the result count. A numeric search returns no records. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionQuery.swift`)

### VeyrandiUI: Ledger session

- A view never publishes an optimistic ledger. The session shows only the durable book. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- Kept reviews of another store or another person can never run here. The person can only discard them. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- A cancelled read means that the view that asked is gone. It is not a failed open. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- A refresh in progress is not a refused save. The save waits for the refresh and then checks its own basis. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- A refusal while another save runs is a failed save with a visible cause. A caller that reads no failure as saved must never see a refused save with no failure. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)

### VeyrandiUI: Money formatting

- Every amount in the balance history text comes from the amount formatter of the exact Money. The plotted Double never reaches a text. (`Sources/VeyrandiUI/Finance/NativeBalanceHistoryText.swift`)

### VeyrandiUI: Money rounding

- Presentation quantization follows the Core currency policy. It runs after the exact totals are calculated. (`Sources/VeyrandiUI/AccountFigures/NativeDifferenceProjection.swift`)

### VeyrandiUI: Purchase decisions

- A match is never proof. Nothing links a purchase to a decision until the person confirms it. (`Sources/VeyrandiUI/Finance/NativeRecordPurchaseSection.swift`)

### VeyrandiUI: Record forms

- Retry reads the form again. An edit after a failed save is not replaced by the older input. (`Sources/VeyrandiUI/Finance/NativeRecordAmountForm.swift`)
- Tags can change after a failed save. Retry then sends the tags that the list shows now. (`Sources/VeyrandiUI/Finance/NativeRecordFieldSheet.swift`)
- Retry reads the form again. An edit after a failed save is not replaced by the older input. (`Sources/VeyrandiUI/Finance/NativeRecordRefundForm.swift`)
- Retry reads the form again. An edit after a failed save is not replaced by the older input. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)

### VeyrandiUI: Refunds

- Owner decisions of 2026-11-08: a foreign purchase takes the amount that the bank credited. The refund of a split purchase has the purchase shares, with a category that the person can change on each share. (`Sources/VeyrandiUI/Finance/NativeRecordRefundForm.swift`)

### VeyrandiUI: Report totals

- Totals keep original amounts, one line per currency, and never convert. ReportFlow decides the side, so a refund lowers the expense and a record left out of reports does not count. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionResults.swift`)
- With a Category filter, a split record counts only its shares in that category, as the reports do (ReportRowSelection). The total of Food is not the whole receipt. (`Sources/VeyrandiPresentation/RecordQuery/NativeTransactionResults.swift`)

### VeyrandiUI: Reviewed command lifecycle

- A review that was not saved does not stay in Unfinished changes after the form closes. (`Sources/VeyrandiUI/Finance/NativeAccountCorrectionForm.swift`)
- An unknown outcome can be a saved change, so the failure text does not say that nothing was saved. (`Sources/VeyrandiUI/Finance/NativeAccountPageActions.swift`)
- An unknown outcome can be a saved change, so the failure text does not say that nothing was saved. (`Sources/VeyrandiUI/Finance/NativeAccountPageActions.swift`)
- An unknown outcome can be a saved change, so the failure text does not say that nothing was saved. (`Sources/VeyrandiUI/Finance/NativeAccountPageSections.swift`)
- The ledger waits for a load in progress. A save that it refuses is shown to the person, not dropped. (`Sources/VeyrandiPresentation/Ledger/NativeCorrectionSubmission.swift`)
- close removes a review that was not saved, so it does not stay in Unfinished changes. An unknown outcome keeps the review, because only the exact command can settle it. (`Sources/VeyrandiPresentation/Ledger/NativeCorrectionSubmission.swift`)
- Only a failed review store call sets reviewStorageUnavailable. A conflict does not mean that the saved reviews cannot be opened. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- releaseUnsaved removes the kept review of a command that was not saved. It checks the original receipt first, because saved means the command was accepted after all. An unknown outcome keeps the review. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- commitOnce sends a command once. A refused command leaves no kept review. An unknown outcome keeps the review for Unfinished changes. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- abandonReviewedCommand with lostReview is for a form that holds only the pointer of a command whose review is gone. The executor then cancels a command with no receipt, where it otherwise refuses. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordAmountForm.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordBatchEditSheet.swift`)
- A retry sends the exact prepared command, so it cannot add a second record. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- While the outcome is unknown, only Retry of the original operation can go on. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- A new attempt replaces the command of a failed one, so the kept review of that command is removed. The receipt is checked first, because an earlier attempt can have been saved after all. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- A later edit replaces a failed save, so Retry cannot send the older input. An unknown outcome stays. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- When the form closes, a command that was not saved leaves no kept review. An unknown outcome keeps it. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- A save that the busy ledger refused changed nothing. It still needs a visible outcome, so failure falls back to save. (`Sources/VeyrandiUI/RecordUndo/NativeRecordCommit.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordFieldSheet.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordLocation.swift`)
- A review that was not saved does not stay in Unfinished changes after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordMetadataForm.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordRefundForm.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)
- A refused save leaves no kept review after the form closes. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)
- A failed Undo stays as a reviewed command that Unfinished changes can save later. A notice that goes away takes the command back, so an Undo that the person no longer sees cannot apply. (`Sources/VeyrandiUI/RecordUndo/NativeRecordUndoNotice.swift`)

### VeyrandiUI: Row amount sign

- An expense shows a minus sign. Income, a refund and a deposit return show a plus sign. Another record takes the sign of its one account movement. A component with more movements, such as a transfer, has no direction in a list. (`Sources/VeyrandiUI/Records/NativeTransactionRow.swift`)

### VeyrandiUI: Save feedback

- justSaved is true only right after a save by the person. A later rate change or sync does not count as that save. (`Sources/VeyrandiPresentation/Ledger/NativeLedgerSession.swift`)

### VeyrandiUI: Split purchase

- Owner decision of 2026-11-08: a part can move money to another account of the person. Such a part is a transfer and is not spending. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)

### VeyrandiUI: SwiftUI bindings

- A binding of a removed part can still be read once. Each closure of amountBinding checks that its part still exists. (`Sources/VeyrandiUI/Finance/NativeRecordSplitEditor.swift`)

### VeyrandiUI: SwiftUI keyboard

- A rotation or the keyboard can leave the focused row outside the viewport. The form then discards the row and the keyboard closes. (`Sources/VeyrandiUI/Finance/NativeAccountCorrectionForm.swift`)

### VeyrandiUI: SwiftUI sheets

- A List does not present a sheet that is attached to a Section. The row owns its sheet. (`Sources/VeyrandiUI/Finance/NativeTransactionPlanRows.swift`)

### VeyrandiUI: Transactions day line data

- The day line reads the rows of NativeFinancialReport and not the days of the list result. The list totals have one line for each currency, and a length needs one unit; the report gives each row a value in the reporting currency, as the Over time chart shows it. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)
- The report has no filters of the list, so the line keeps only the rows of the events that NativeTransactionQuery returns. An event can have a row for each of its categories; with a category filter the line keeps only the rows of that category, so a strand is the amount of the category and not of the event. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)
- The count of records of a day comes from the events of the list, not from the report rows. An event of the list that has no income, expense, or refund row therefore makes its day a day with records, and a tap can select that day. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)
- A refund subtracts from the expense of its day and from the amount of its category. A row with no value, which is a row with no rate, makes its day incomplete and not zero. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)
- The period has 366 days at most, which is the limit of the report. A date range with one open end has no period, because the line needs a first and a last day. The Draft, Planned, and Dated after today states have no period, because the report has recorded rows only. The owner did not confirm the states with no line. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)
- The weekday of the first day comes from the count of days after Monday, 1970-01-05, so the type needs no Calendar. (`Sources/VeyrandiUI/Finance/NativeTransactionDayLine.swift`)

### VeyrandiUI: Trash cascade

- Trashing a record also trashes its linked refunds and settlements. The review names them. (`Sources/VeyrandiUI/Finance/NativeRecordReviewSheet.swift`)

### VeyrandiUI: Undo banner

- The banner has no timer. VoiceOver hears the text and then lands on the action. (`Sources/VeyrandiUI/RecordUndo/NativeRecordUndoBanner.swift`)

### VeyrandiUI: Undo notice

- The notice has no timer (DESIGN.md section 2). It stays until the next write or a dismiss. A retry sends the same command, so it cannot apply twice, and an unknown outcome keeps the notice until the retry settles it. (`Sources/VeyrandiUI/RecordUndo/NativeRecordUndoNotice.swift`)

### VeyrandiUI: Surface layers

- NativeAccountList is the list of the Capital root. No pushed page repeats it. (`Sources/VeyrandiUI/Finance/NativeAccountList.swift`)
