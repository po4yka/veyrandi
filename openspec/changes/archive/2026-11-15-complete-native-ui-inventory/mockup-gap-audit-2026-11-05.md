# Mockup gap audit (2026-11-05)

This audit compares `docs/design/mockups/` with the native app at `7506a713`. It is static analysis: nothing was built or run. It does not prove that a behavior works, and it does not complete a task. Mockups do not accept a proposal; `DESIGN.md` and the product contracts remain the authority. Rows that the reports mark as a proposal or as needing an owner decision are not accepted scope.

A feature counts as implemented only if it is reachable from `NativeAppView` and its action reaches a real command and storage. Classes: MISSING, UI-ONLY, LOGIC-ONLY, UNREACHABLE, PARTIAL, STUBBED. Rows can overlap between areas.

## Refresh at 2026-11-10

The tables below are the record of 2026-11-05. This refresh checks each gap row again against the code of branch `claude/plans-4-2f-95a503` on 2026-11-10. It is static search only: nothing was built or run, and a row marked implemented has its view and its command or storage found, not every sub-feature traced. Row numbers count the data rows of each section's gap table from 1.

- Implemented: the feature is now reachable and wired.
- Deferred: an open task or an owner decision names it as later.
- Open: still missing or partial. Each open row stays a gap for task 9.1 until a task implements or defers it.

| Section | Implemented | Deferred | Open |
| --- | --- | --- | --- |
| Overview, records, entry, capture and import (40) | 1, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 17, 19, 20, 21, 22, 23, 24, 25 to 33, 35 to 39 | 2, 15 (inline edits) and 16 (task 3.2); 40 (task 5.2c) | 8 (Plan ahead: Planning lane), 18 (Analytics report export: Analytics lane), 34 (goal Next line: Capital lane) |
| Planning and calendar (36) | 1 to 36 (9 and 16 to 36: see the update of 2026-11-11 below) | none | none |
| Capital and life tools (27) | 1 to 6, 8 to 20, 24, 25, 26 | none; 21 to 23 removed (owner decision 2026-11-11: no business tools) | 7 |
| Analytics and purchase decisions (33) | 1, 2, 3, 5, 6, 7, 8, 9, 11, 14, 31, 33 | 4 (task 4.4); 26 (task 5.2c) | 10, 12, 13, 15 to 25, 27 to 30, 32 |
| Ask AI (30) | 1 to 29 (8: OpenRouter usage only; 10, 12 to 14, 16, 20, 23 to 28 on 2026-11-11) | 30 (owner decision of 2026-11-11) | none |
| Settings, connections and services (38) | 1, 2, 4 (smaller scope), 8, 9, 17, 18, 24, 25, 26, 33, 34 | 3 (connections, task 5.2); 5 and 6 (task 8.2); 22 (first-release connections); 35 (task 4.4) | 7, 10 to 16, 19, 20, 21, 23, 27 to 32, 36, 37, 38 |
| System surfaces, visuals and iPad (36) | 1 to 5, 7 to 14, 26, 31, 32 | none | 6, 15 to 25, 27, 28, 29, 30 (system placement accepted on 2026-10-18), 33 to 36 |

Totals: 160 implemented, 12 deferred, 64 open, 3 removed by an owner decision (Capital 21 to 23), and 1 row that is not a gap (Capital 27). The open rows are product gaps, not defects of the delivered screens. Analytics 15, 18, 28 and 29 fall under open task 4.4 and Overview 30 under open task 3.2, but those tasks do not name them, so they stay open. Task 9.1 needs each open row implemented or deferred by its owning task before it closes.

The requirements of the 64 open rows are in [open-gap-requirements.md](../../implement-open-native-gaps/open-gap-requirements.md), keyed by section and row (for example `AN-10`). Read that file, not the mockup, for an open row. The handoff and HTML line citations in the tables below refer to commit `7506a713`; read them with `git show 7506a713:<path>` after the mockups are removed.

### Update 2026-11-11: Planning and calendar rows 9 and 16 to 36 (task 4.2i)

Each row now has a view on a native route and a command or a stored field. Rows 9 and 35 were already implemented on main before this update; the other rows were implemented by task 4.2i. Checks are in evidence "Planning and calendar audit rows (task 4.2i, 2026-11-11)".

| # | Native evidence |
| --- | --- |
| 9 | Cash budget page, Fund envelopes: `NativeCashBudgetProposalForm` with selected envelopes, Allow partial, and one reviewed command (`NativeCashBudgetProposalPreparation`, task 4.2g). |
| 16 | Plan page, Estimate or Range and quote: `NativePlanEstimateSheet` with target, range, quote source, observed and valid-until days, confidence, Why it changed and Revisions; `NativePlanEstimates.revise` stores `NativePlan.quote` and `revisions` in the life book. |
| 17 | New purchase and Edit plan: quantity, Price not known yet, price each, currency, Delivery or fees with Included in the price, live Total, confidence and priority; `NativePlanPurchase` writes the item and fee costs. |
| 18 | Plan page Duplicate (`NativePlanTemplates.duplicate`, the form with `Links, funding and payments are not copied.`) and Save as template; Plans toolbar Templates with Use and Delete template; Start from a template in the form; `NativeLifeBook.planTemplates` is stored. |
| 19 | Planning lead: Remaining hero, sentence, pace chart with the planned-aware even-pace line (owner decision 2026-11-09), the scope sheet with Edit budget, and `No budget yet` with the capsule `Set a budget`. |
| 20 | Cash budget page, Pool sources: included and excluded accounts, deficit, currencies without a rate, and what budgets, goals and plans hold (`NativeCashBudgetPool`); the footnote says that expected income and credit are not counted. |
| 21 | Edit account: Use for plan funding (`NativeAccountTerms.liquidFunding`); credit and investment accounts never fund. |
| 22 | Add chooser on Planning: Plan ahead with Subscription, New purchase and New expense or event; Planning More: Set a budget or New budget, Add subscription, New purchase, New expense or event. |
| 23 | Subscriptions page (`ShellRoute.subscriptions`): Add subscription, search, and the groups Active, Paused and ending, Ended, Archived; the Planning block lists the active group, `Paused, ending and ended` with a count, and All subscriptions. |
| 24 | Subscription page: charge amount hero (a range when the price varies), state chip, Coming up (Renews or First charge, Trial ends, Access ends) and Paid this year. A native renewal has no occurrence sheet, so the next charge row is a fact and the calendar row opens this page. |
| 25 | Cancel subscription: end of the period, Today or On a date; the state is cancelling until the day (`SubscriptionProfile.cancelOn`) and ended after it; Keep subscription runs the terms again. |
| 26 | Undo after a saved subscription change (pause, resume, cancel, keep, archive) through a reviewed command, and Undo after a plan save on the plan page and the Plans page. |
| 27 | Delete permanently on an archived subscription; recorded payments stay and no list shows it. |
| 28 | Subscription form: Price varies with Lowest and Highest (lowest, charge, highest in order) and Estimated on renewals; Fixed term with Terms end. |
| 29 | Edit subscription: Apply from Next charge, Today or On a date (`NativeSubscriptionEditing.applyStart`). |
| 30 | Review subscriptions, Could save: Pause and Cancel subscription by swipe and context menu open the reviewed lifecycle form. |
| 31 | Planning: Review subscriptions shows `N to review` (decision points and usage questions). |
| 32 | Subscription costs, By type: stacked monthly columns by type and the cumulative lines of the next and the last 12 months. |
| 33 | Budget form: Repeats switch; one cycle uses a custom financial-day period from the start date through the end date. |
| 34 | Budget envelope category picker: New category with Add category; the save creates the expense category with the budget. |
| 35 | Settings, Week starts on: the interface preference sets the first weekday of the display locale, which the calendar grid and the Planning agenda use (`ba5c8cd8`). |
| 36 | Planning: Trips and events block; its pages stay in the Planning stack (`ShellRoute.planningOverview`). |

## Overview, records, entry, capture and import

Update 2026-11-11 (branch `claude/strange-pike-2a4920`): rows 5, 7, 12 (month stepper), 17, 19, 23, 25 to 33, 35, 36, 37 and 39 are implemented, with tests in evidence "Task 3.2 shared records and the Overview and entry gaps". Rows 8, 18 and 34 are implemented except for one part each, which another lane owns: Plan ahead (Planning), the Analytics report export (Analytics) and the goal Next line (Capital). Row 23 reaches import from Settings, from setup with no account, and from Add; the Overview has no separate capsule.


Static analysis at HEAD 7506a713. Nothing was built or run. Handoff = docs/design/mockups/root-screens.handoff.md.

### Gaps

| # | Gap | Class | Severity | Mockup evidence | Native evidence |
| --- | --- | --- | --- | --- | --- |
| 1 | Transactions row swipe and row menu (Edit, Duplicate, Trash, Select) | MISSING | High | handoff 747; spec/04 line 251 | TransactionsRoot.swift:178-205 is a plain Button row. `swipeActions` and `.contextMenu` occur only in Attachments, Life, Purchases, DifferenceCard |
| 2 | Split and Undo split (editor, live remainder, Split group) | LOGIC-ONLY (Core data shape) | High | handoff 754, 2281-2285 | Core `ClassificationSplit` exists. No split command or view in Application or UI (rg "Fully split", "Undo split", "SplitEditor": 0). NativeRecordMetadataForm edits one component only |
| 3 | Refundable deposit lifecycle: Refundable deposit sheet, Return deposit, Retain deposit, group trash and restore, limits | LOGIC-ONLY | High | handoff 1835-1873 | Core: Planning/PlanActualDeposit.swift, PlanActualDepositValidation.swift. UI: only labels at NativeTransactionRow.swift:129-131. rg -i deposit in Sources/VeyrandiUI/Plans: 0 |
| 4 | Foreign-currency expense or income: Currency and Rate levels, accepted rate, Open converter | MISSING | High | handoff 694, 722 | NativeEntryPreparation.swift:28-31 throws currencyMismatch. NativeEntryForm has a rate field only under transferTerms (:135-148) |
| 5 | Planned payment and Refund in the entry form; Record payment; Cover with a transfer | MISSING | High | handoff 650, 738 | NativeEntryDraft.swift:4 `case expense, income, transfer`. rg "Record payment", "Cover with" in UI: 0 |
| 6 | Linked refund on a record: Record a refund, refunds list, net, purchase link, trash with purchase | PARTIAL | High | handoff 739, 885; root-screens.html:10785, 10792 | NativePurchaseRefund works, reachable only through NativePurchaseDecisionsPage > NativePurchaseReviewSection:150. NativeTransactionDetail.swift has no refund action or section. NativeRecordActions.trash moves selected events only |
| 7 | Account page: records list, More menu, Reconcile, Include in totals, Add currency unit, Archive, Cover, Add a record | PARTIAL | High | handoff 750; spec/05 lines 263-268 | NativeAccountDetail (NativeAccountList.swift:273-285) shows row, opening, history only. Reconciliation exists in Core (ReconciliationModels.swift) with no Application or UI use. Edit covers rename and opening |
| 8 | Add chooser groups: Templates, Plan ahead, Import a bank file, All drafts | PARTIAL | High | handoff 656, 737, 743; 3167, 3236 | AddSheet.chooser (:139-158) has Manual, With AI, Drafts, Repeat recent. Templates only through Settings (NativeTemplateList:105). Plan ahead: 0 hits. NativeBankImportSheet is opened only at TransactionsRoot.swift:258 |
| 9 | Save as template from form and record; Duplicate from record | MISSING | Med | handoff 743-744 | rg "Save as template": 0. Duplicate in UI appears only for import rows. Repeat recent covers a part of Duplicate |
| 10 | Batch Edit in Select mode (Category, Tags, Trip, Account) | PARTIAL | Med | handoff 748, 932 | TransactionsRoot.swift:216-231: Select and Move selected to Trash only |
| 11 | Undo notice after Trash, batch, in-place edit | MISSING | Med | handoff 749 | rg -i undo in Finance, Entry, Transactions: 0. Trash page and Restore work |
| 12 | Filters: Tag, Payee, Amount, State, calendar Day; removable tokens; month stepper | PARTIAL | Med | handoff 758, 912-918 | NativeTransactionQuery.swift:5-12 has text, account, purpose, category, currency, start, end. NativeTransactionFilters has no others; one Clear capsule |
| 13 | Recent searches | MISSING | Low | handoff 758 | rg "recent ?search" -i: 0 |
| 14 | Transactions day groups with totals, Matching summary, Drafts block, plan rows | PARTIAL | Med | root-screens.html:4090-4116, 6225 | TransactionsRoot.swift:178 flat ForEach; query returns events only. Drafts appear only in the Add chooser |
| 15 | Record page: Source and dates, Evidence, Trip, in-place Category, Tags | PARTIAL | Med | handoff 723, 746 | NativeTransactionDetail.swift:44-68 has classification, payee, reports, attachments, movements. Category and Tags change through Edit; Trip link only from a trip context |
| 16 | Location level and record location | LOGIC-ONLY | Med | handoff 753, 2275-2279; spec/08 lines 18-24 | `annotations.place` is stored and preserved (NativeEntryPreparation:123). CoreLocation, MKLocalSearch, Location views: 0 hits |
| 17 | Record PDF, Account statement PDF | MISSING | Med | handoff 757 | rg "Create PDF", UIGraphicsPDFRenderer: 0. PDF only appears as an attachment and capture type |
| 18 | Export entry points: Transactions More, filtered records, Analytics report | PARTIAL | Med | handoff 756 | NativeDataExport.swift:130-143 JSON and record CSV in Settings only |
| 19 | Text card and Voice: Planned card, repeat words, tomorrow, yearly assumption, duplicate block | PARTIAL | Med | handoff 648-653, 894; 3595 | NativeCaptureModels.swift:7 `case expense, income`. Parser dates (:354-355) today and yesterday only. rg repeat, recur, duplicate in Capture: 0 |
| 20 | File import of an invoice: Planned or Recorded answer; statement rows | PARTIAL | Med | handoff 655 | NativeCaptureParser:143 raises `.invoice`, and the card says Save records it as paid (ReviewList:291) |
| 21 | Bank import: Undo import | MISSING | Med | handoff 656, 1380 | rg -i undo in Import: 0. NativeBankImportDone has Done only |
| 22 | Bank import: repeat column to plans; balance line after import | MISSING | Med | handoff 977, 1374, 1376, 3236 | rg repeat, recur in Application/Import: 0 relevant. NativeBankImportReview has no balance text |
| 23 | Import from Settings, Overview capsule, a space with no account; name Import a bank file | PARTIAL | Med | handoff 755, 3236; spec/06 lines 31-33 | Only Transactions entry, labelled Import statement (TransactionsRoot.swift:252, ImportSheet title). AppShell.swift:31 forces first-account setup before any import |
| 24 | Method availability: one state, unavailable tile, explanation with cause, fix, form, other method | PARTIAL | Med | handoff 668 | AddSheet method (:238-256) only disables on busy. Causes show inside the flow (NativeCaptureFlow.swift:213-230). FoundationModels unavailable falls back silently to the baseline parse (FoundationModelsCaptureExtractor.swift:13-14) |
| 25 | Entry defaults: default category, date mode, optional fields, keypad, arithmetic | PARTIAL | Med | handoff 672-676 | NativeEntryDefaults.swift:9-11 has mode, units, revision. NativeEntrySettings pages: mode, account |
| 26 | Category chip field: six chips, All with search, From rule | PARTIAL | Med | spec/06 lines 41-47 | NativeEntryCategoryPicker.swift:55 is a Picker |
| 27 | Attachment and Location rows in the entry form | MISSING | Low | handoff 753 | NativeEntryForm has neither. Attachments work after save |
| 28 | Possible duplicate hint in the form | MISSING | Low | handoff 891 | rg "possible duplicate" -i: 0 |
| 29 | Draft method badge (Text, Voice, Receipt, Document) and delete with ask | MISSING | Low | handoff 677, 742 | NativeEntryDraft has no capture source; AddSheet.retainedDrafts (:274-296) shows kind and note |
| 30 | Archived-account banner on a resumed draft | PARTIAL | Low | handoff 888 | Only the generic default-account message; payee and category have archived text |
| 31 | Saved level: payee, signed amount | PARTIAL | Low | handoff 929 | AddSheet.saved (:361) generic text |
| 32 | Amount first: other fields under More details, Payee under amount | PARTIAL | Low | handoff 672-673; spec/06 lines 54-56 | NativeEntryForm.swift:64-90 reorders the amount only |
| 33 | Reorder accounts | MISSING | Low | handoff 751 | `.onMove` only at NativeCatalogList:43 and OverviewCustomization:54 |
| 34 | Goal tile foot Next EUR 250 on 1 Oct; Reached state | PARTIAL | Low | handoff 1675, 1677 | NativeOverviewTile.swift:179 To go only. rg Reached in Overview: 0 |
| 35 | Liabilities tile: Next payment foot, percent in the change line | PARTIAL | Low | handoff 1684 | Tile:161-178 shows amount and Change since. compactPercent is computed (NativeOverviewLiabilityProjection:36-41) and unused here |
| 36 | Assets tile: Shares are not shown caption with an overdraft | PARTIAL | Low | handoff 1591 | NativeOverviewShares:7-9 returns nil; rows show Unavailable percents (Tile:148-159); no sentence |
| 37 | Tile empty sentences No records this week, No spending | PARTIAL | Low | handoff 1600s | rg in NativeOverviewTile.swift: 0. Not run, so the rendered zero state is inferred |
| 38 | Voice: route picker stays in the transcript phase | PARTIAL | Low | handoff 3585 | NativeCaptureVoiceInput body renders NativeCaptureRoutePicker in all phases. Shows only with a cloud route |
| 39 | Voice: Saves to line in the transcript phase | PARTIAL | Low | handoff 3552, 3584 | Transcript footer holds path and failures. Not found in Voice input |
| 40 | Read-only space and Viewer states on entry and records | MISSING (likely deferred) | Low | handoff 2281, 760 | rg readOnly, canWrite, Viewer in Finance, Entry, Destinations, Shell: 0. Mockup itself uses One space until spaces persist from 2026-10-12 (1873) |

### Fully implemented

- Overview: six tiles with routes, Customize with reorder, Cash flow, Accounts, Upcoming, Categories, Trips, Insight blocks.
- Difference card: state sentences including tie, Estimate conversion basis, numeric roll, context menu, and intents.
- Net worth tile: cash flow and valuation split; Week comparison with last week.
- Form: Expense, Income, Transfer (cross-currency, fee), Edit, payee, tags, rule suggestions, conflict, retained drafts, Keep draft dialog, Add another.
- Repeat recent; template Use now from Settings; entry mode and default account persisted.
- Record detail, payee and note form, report exclusion, reviewed trash, batch trash, Trash list and Restore, Waiting to sync marker.
- Search on note, payee, account, category, and amounts, with hidden-amount protection.
- Attachments: photo, PDF, viewer, remove, 10 MB limit, unavailable state; store from repository.
- Calendar page with Add on a day.
- Capture: Text card with example, real Speech transcriber, heard marks and count, Record again, VisionKit camera, crop, Vision text, PDF and text file input, scan sweep, send review, Foundation Models route, cloud route, summary sentence, Selected row, quote, card edit, Not understood group, Keep image toggle, save through the ledger.
- Bank import: CSV, TSV, XLS, XLSX, OFX, QFX, QIF readers, locked and empty errors, column map, formats, planned accounts (Create, Target, Skip), new categories and groups, emoji removal, duplicates, atomic command with retry.
- Native converter in Settings and trips.

### Not verified

- Nothing was run: visual output, motion, VoiceOver, real Speech, camera, and model behavior are unobserved.
- Row 37 and row 39 rest on searches of named files.
- NativeOverviewOptionalSection (budget, subscriptions, goals, debt blocks) was not read in full.
- Reachability of Purchase decisions from Planning was not traced to the root.
- Later handoff sections after 2026-10-18 were sampled by keyword, not read in full. A later section can supersede a row.
- Multi-component transfer edit and fee edit were not traced in full.
- iPad two-pane Transactions: `NavigationSplitView` has 0 hits in Sources/VeyrandiUI; left to the iPad lane.

## Planning and calendar


Static analysis only. Nothing was built or run. Base: main at 7506a713. Paths are relative to the repository root.
"Handoff" means docs/design/mockups/root-screens.handoff.md; "Calendar handoff" means docs/design/mockups/upcoming-calendar.handoff.md.

### Key structural finding

The app has two plan models.

- `NativePlan` (Sources/VeyrandiApplication/Life/NativeLifeBook.swift:211) is the only reachable plan. It holds name, kind, status, archived, targetDate, estimate, category, note, and wishlist. It persists through `SwiftDataLifeBookStore` (Sources/VeyrandiPersistence/Life/LifeWireBook.swift:226).
- The Core model and its engines exist: PlannedSpending, CostComponents, PaymentStage, Milestone, PlanActualLink, DepositExposure, Scenario, PlanCostEngine, PlanActualEngine, PlanCompletionEngine, PlanComparisonEngine, ForecastRun.
- No file in Sources/VeyrandiApplication, Sources/VeyrandiUI, App, or Sources/VeyrandiPersistence names PlanCostEngine, PlanCompletionEngine, PlanActualEngine, or ForecastRun. A case-insensitive search for PlannedSpending, PaymentStage, and Milestone in Sources/VeyrandiPersistence found nothing.

The second structural gap is recurring obligations. `Obligation`, `Occurrence`, and `CalendarOverride` have no user in Application, UI, App, or Persistence, except the subscription expansion that reads slots. No command can skip, postpone, approve, or link an occurrence.

### Gaps

| # | Gap | Class | Severity | Mockup evidence (handoff line) | Native evidence |
| --- | --- | --- | --- | --- | --- |
| 1 | Occurrence sheet with Approve, Skip, Postpone (Tomorrow, In a week, On a date), Record early, per-occurrence Undo, statuses (Planned, Remaining, Approved, Paid, Skipped, Postponed, Overdue) | LOGIC-ONLY (Core slot states and CalendarOverride only; no command, UI, or persistence) | High | Handoff B2 1112-1136 | Core: ObligationCalendar.swift:16-30. rg `recordEarly`, `Record early`, `NativeOccurrence`, `occurrenceSheet`, and `Planned payment` found no UI sheet. NativeOverviewUpcomingRow has no NavigationLink or Button (NativeOverviewSources.swift). Upcoming list is read-only (NativeOverviewSources.swift:154-175). rg `CalendarOverride`, `overrides` in Application and UI: no match |
| 2 | Repeating payments: rules that are not subscriptions (rent, groceries), the Planning block, rule sheet, Edit, Pause, Resume, End, this-or-later scope, month-end clamp for a plan | LOGIC-ONLY | High | Handoff B2 1112-1136; DESIGN spec 03 line 9 names "recurring payments" as Planning scope | rg `Repeating payment`, `RecurringPayment`, `PlannedPayment` in Sources and App: no match. `Obligation` not persisted. The upcoming projection covers only `.subscription` and `.recorded` (NativeOverviewSources.swift:162,170). Entry form has no planned or repeat state: rg `Planned`, `.planned` in UI/Entry and Application/Entry: no match |
| 3 | Link an existing record to a plan or a renewal; one payment covering several plans; allocation amount; Plans section and Unlink on the record page | LOGIC-ONLY | High | Handoff B2 1114-1125 | Core: PlanActualLink, SubscriptionActualLink. rg `SubscriptionActualLink`, `actualLink`, `Link to plan`, `Link a record` in UI and Application: no match. The only link is the wishlist Bought link to a confirmed purchase (NativeWishlist.swift). NativeSubscriptionFacts.swift:49 says "Only explicitly linked records count as recorded", but no route creates such a link. The review charge check is read-only |
| 4 | Plan components, payment stages, deposits, refundable exposure, booked note; event form (type, timing window, trip link, priority, stage editor, live notes) | LOGIC-ONLY (Core only; not persisted) | High | Handoff B5 1264-1280 | NativePlanForm.swift:88-133 has name, type, status, target date, currency, estimate, category, note. NativePlan has no such field. "New expense or event" uses this same form (NativePlansPage.swift:237) |
| 5 | Plan funding sheet: assigned, unassigned, shortage; goal and pool sources; held amounts; cancel with release; goal row "Assigned to plans" | LOGIC-ONLY for plans; budget and goal funding exist | High | Handoff B5 1279-1290; 1803-1815 | NativePlan has no funding field. NativePlanPage.swift has no "Assign money" or funding section. rg `Assign money` in Plans: no match. NativeGoalDetail assigns cash to the goal only |
| 6 | Plan summary figures: Paid, Assigned, Still to pay, Shortage, Exposure | PARTIAL | High | Handoff B4 1221-1236; 2525-2540 | NativePlanDiscovery.swift:126 summary and NativePlansPage.swift:161-185 show count, estimated total, Partial only. docs/planned-spending/README.md requires cash need and assigned |
| 7 | Plan page: next action (Set a price, Pay on date, Record the payment), Record payment capsule, paid sentence, status chip, Payments | PARTIAL / MISSING | High | Handoff B4 1225, 1234 | NativePlanPage.swift:44-76 shows facts only. rg `nextAction`, `Next action`, `Set a price`, `Record payment` in Plans: no match |
| 8 | Budget target rules: refill, fixed, recurring, by-date; contribution amount; priority; minimum and protected reserve | LOGIC-ONLY; the app actively rejects them | High | Handoff Budget workflows 2340-2375 | NativeCashBudgetPreparation.swift:33-34 throws "unsupported cash budget" unless policy is manual, target nil, minimumReserve nil, priority 0. NativeCashBudgetForm has no such field |
| 9 | Funding proposals: selected-category proposal, partial or all-or-nothing, single reviewed confirmation | LOGIC-ONLY | High | Handoff 2362-2368 | Core: FundingProposals.swift, FundingProposalState.swift. rg `FundingProposal` in Application, UI, App: no match |
| 10 | Move or reassign funding between envelopes and periods, with before and after values, shortfall, protected confirmation | LOGIC-ONLY; adapter throws | High | Handoff "Moves and recovery" 2374-2385 | NativeCashBudgetUsePreparation.swift:98 throws on `.reassigned`. No move route in NativeCashBudgetDetail. Only consumed and released exist |
| 11 | Calendar Planned view: planned rows and "Planned payments are not paid yet", cost card for the month, ranked rows, 12-month forecast, subscription detail from a row, Add subscription from Planned | MISSING | High | Calendar handoff 5-6, 110-116, 456-468 | NativeCalendarPage.swift shows the month from `NativeMonthReportInput` (spending), and NativeCalendarGrid.swift lists records. rg `Planned` in UI/Calendar: no match |
| 12 | Planning agenda and week strip: 14-day day-grouped Upcoming on Planning, day selection scrolls, Expand opens month grid sheet | MISSING on Planning (Overview has a separate read-only list) | High | Handoff 256-267 | PlanningRoot.swift:31-73 sections: Budgets, Subscriptions, Purchase decisions, Plans, Life tools, Goals, Drafts. `.calendar` is opened only from TransactionsRoot.swift:218 |
| 13 | Affordability scenarios: horizon, floor, dated balance path, shortfall, snapshot, rerun, apply | MISSING (Core `Scenario`, ForecastRun unused and not persisted) | Med-High | Handoff 2570-2588 | rg `scenario` -i in UI and Application: only NativeBudgetPreviewFixture.swift. rg `affordab`, `PlanScenario` in Sources and App: no match |
| 14 | Option comparison: candidates, costs, frequency, horizon alignment, earnings equivalents, choose option revises estimates | LOGIC-ONLY (PlanComparisonEngine) | Med-High | Handoff 2589-2610 | No Application or UI user of PlanComparisonEngine. Purchases lane has a purchase check (NativePurchaseCheck), which I did not audit against this section |
| 15 | Plan lifecycle: reviewed status command with reasons and dates; booking and fulfilment evidence; completion read; milestones with waivers, reminder requests | PARTIAL (status picker in the form, Archive/Restore) / LOGIC-ONLY (Milestone, PlanCompletionEngine) | Med-High | Handoff 2543-2565 | NativePlanForm.swift:106 status Picker with no reason, date, or review. NativePlanPage.swift:141-155 Edit and Archive only |
| 16 | Estimate sheet: breakdown, totals, range, quote source and expiry, confidence, revisions with why it changed | LOGIC-ONLY (EstimateRevision, PlanCostEngine) | Med | Handoff B5 1277-1278; B4 1226 | One optional `estimate: Money?` on NativePlan. rg `quoteSource`, `EstimateRevision` in UI and Application: no match |
| 17 | Purchase form details: quantity, price each, delivery or fees with Included, Price not known, confidence, priority, live Total | PARTIAL | Med | Handoff B4 1241-1243 | NativePlanForm has estimate, not quantity or fees. Note text covers an empty estimate |
| 18 | Duplicate plan and plan templates (Save as template, Templates list, Use, Delete) | MISSING | Med | Handoff B4 1248-1252 | NativePlanPage.swift:141-155 no Duplicate. rg `template|duplicate|Copy of` -i in UI/Plans and Application/Plans: no file |
| 19 | Planning lead: Remaining hero, pace chart, No budget yet with Set a budget, scope sheet | PARTIAL (hero and pace live in NativeBudgetDetail, not on root; root has New budget and rows) | Med | Handoff B1 1048-1053 | PlanningRoot.swift:31-62; NativeBudgetDetail.swift:31; `Text.shell("No budget records yet")` line 49 |
| 20 | Cash budget as envelopes: pool breakdown (included and excluded accounts, deficit, unknown rates, expected income, goal and plan reservations) | PARTIAL | Med | Handoff 2345-2358 | NativeCashBudgetDetail.swift:90-98 shows Unassigned pool and Funding shortage only. A cash budget has one category (form:123, rules[0]) |
| 21 | Account setting "Use for plan funding" | MISSING as a user control (the assignment forms read `inclusion.liquidFunding`) | Med | Handoff 1803-1815 | rg `Use for plan funding` in Sources: no match. NativeAccountCorrection.swift:35-36 derives it. Capital lane should confirm |
| 22 | Planning entry points: Add chooser "Plan ahead" (Subscription, New purchase, New expense or event); Planning More menu | MISSING for the chooser | Med | Handoff B3 1151; B4 1220 | rg `subscription|plan|purchase|goal|budget` -i in Sheets/AddSheet.swift: no match. Planning uses capsules. Root Add is record-only for these |
| 23 | Subscription list sheet: groups (Active, Paused and ending, Ended, Archived), Search subscriptions, "Paused, ending and ended" cell | PARTIAL | Med | Handoff B3 1152; 1714 | PlanningRoot.swift:164-172 lists every subscription flat. `.searchable` only in the picker. Archived rows are not filtered or grouped |
| 24 | Subscription page: Coming up (next charge opens occurrence, Trial ends, Access ends), Paid this year, charge amount hero, chip | PARTIAL | Med | Handoff B3 1153; Calendar handoff 110 | rg `Coming up`, `comingUp`, `Paid this year`, `paidThisYear`: no match. NativeSubscriptionFacts.swift shows Scheduled dates, history, state |
| 25 | Cancel subscription flow: end of period, Today, On a date; cancelling state until date; Keep subscription | PARTIAL (`End local tracking` with a date) | Med | Handoff B3 1179-1180 | NativeSubscriptionLifecycleForm.swift:8-9 choices pause, resume, end, archive, restore. rg `Keep subscription`: no match |
| 26 | Undo for subscription pause, resume, and plan save; budget has Undo | PARTIAL | Low-Med | Handoff B3 1178; B4 1245 | Undo notice used only by budget forms (NativeBudgetUndoNotice users). Reviewed commands with Saved state replace it for subscriptions, which may be an acceptable decision |
| 27 | Subscription Delete permanently (archived only) | MISSING | Low-Med | Handoff B3 1182 | NativeSubscriptionEditing.swift:4-9 has no delete case. No destructive action in Detail |
| 28 | Subscription Price varies (Lowest, Highest, Estimated rows) and Fixed term | PARTIAL | Med | Handoff B3 1158-1160; Found review range | rg `Lowest`, `priceRange`, `varies`, `Fixed term` in subscription fields: no match. Only `unknownCharge` and Declared access (Trial, Prepaid, Active, Grace) |
| 29 | Edit price from a chosen day (Next charge, Today, date) | NOT CONFIRMED | Low-Med | Handoff B3 1183 | NativeSubscriptionFields.swift:60,97 handles effective terms, EditorFields:72 says earlier terms remain. I did not read how the day is selected |
| 30 | Could save actions: Pause and Cancel from the review page | PARTIAL | Low | Handoff 1721 | NativeSubscriptionSavingsSections.swift:14-30 lists rows without Link or Button. Pause is reachable from subscription detail |
| 31 | Review cell count ("7 to review") | PARTIAL | Low | Handoff 1718 | PlanningRoot.swift:156-162 plain "Review subscriptions" |
| 32 | By type stacked columns, Compared with the last 12 months as cumulative lines | PARTIAL (text rows) | Low-Med | Handoff 1740-1742 | NativeSubscriptionTypeSection.swift:30-45 shows values; rg `Chart {`, `BarMark`, `LineMark` count there: none |
| 33 | Budget cycle: explicit custom financial-day period, repeating or one-cycle switch | PARTIAL (days N, anchor, and horizon can express the period) | Low | Handoff 2300-2310 | Core `BudgetCycle` days, weeks, months, years (BudgetPeriodEngine.swift:1-2). NativeBudgetForm.swift:157-177 |
| 34 | Budget envelope with typed categories | PARTIAL | Low | Handoff 2361 | Envelope picker "Choose a category" (NativeBudgetEnvelopeSection.swift:152). Cash form has New category. Not read further |
| 35 | Week-start preference for calendars | PARTIAL (locale only) | Low | Calendar handoff 34-37; Handoff 262 | NativeCalendarPage.swift:35 uses `locale.calendar.firstWeekday`. rg `Week starts`: no setting in the planning sources |
| 36 | Trips and events block on Planning | UNREACHABLE from Planning (reachable from Overview) | Low | Handoff B2 1114; B4 1218 | OverviewRoute `.trips`, `.trip`; no match in PlanningRoot.swift. Trip editing belongs to Overview, so another lane should audit behaviour |

### Fully implemented (traced to a route and a commit)

- Budget create, edit, remove, Undo through `ledger.commit`: PlanningRoot, NativeBudgetForm, NativeBudgetSubmission.swift:29, NativeBudgetRemoveSection.
- Budget check warnings: no income, over income, over cash, below spent, unbudgeted (NativeBudgetCheck.swift:7-11).
- Cycles, rollover modes, rollover cap, period stepper, pace chart, daily page (NativeBudgetForm.swift:157-188, NativeBudgetPaceSection.swift:59, ShellRouteView.swift:30).
- Expense-limit Cover (NativeBudgetDetail.swift:60, NativeBudgetCoverForm).
- Cash budgets: create, edit, assign, consume, release with protected confirmation (NativeCashBudgetDetail, NativeCashBudgetUseForm.swift:245-259).
- Goals: create, edit, target, deadline, cash assignment, progress (NativeGoalForm, NativeGoalDetail, NativeGoalSubmission). The goal page goes beyond the mockup (handoff 1023).
- Subscription form, picker with search and common services, custom start, found review with dismiss (NativeSubscriptionPicker, NativeSubscriptionFoundReview).
- Subscription lifecycle: pause, resume, end, archive, restore, reactivate through reviewed commands (NativeSubscriptionLifecycleForm, NativeSubscriptionDetail.swift:31-34).
- Open website with confirmation, type, paid-from, reminder lead time, Still using (NativeSubscriptionDetailsSection).
- Subscription costs: radial plot, renewal calendar, charge stream, share of the month, what-if, month or 12 months (NativeSubscriptionCostsPage, NativeSubscriptionCostViews).
- Subscription review: decisions, account expiry, charge check, usage, could save, overlaps, paid from, reminders (NativeSubscriptionReviewPage).
- Price history chart (NativeSubscriptionPriceHistory).
- Plans page: All, Purchases, Expenses, search, filters including date range and category, archived visibility, wishlist (NativePlansPage, NativePlanFilterSheet, NativePlanDiscovery). Writes reach `NativeLifeSession.update` and SwiftDataLifeBookStore (App/NativeLifeComposition.swift).
- Recorded calendar: month grid, day records, Add on selected date (NativeCalendarPage, NativeCalendarGrid.swift:125), reached from TransactionsRoot.swift:218.
- Planning drafts recovery (NativePlanningDraftList); not in the mockup.

### Simulated in the mockup

- Plan and subscription writes are in memory in the mockup. Native persists what exists.
- Veyrandi does not contact a provider in either surface; "Pause" and "End" are local tracking.
- Discovery was a fixture in the mockup; native has SubscriptionDiscovery and NativeSubscriptionDiscoveryReview.

### Not verified

- Nothing was built or run; no reachability was checked at runtime.
- Budget: historical terms, closed snapshots, carry provisional state, generation recheck, foreign-write message, undo refusal rules. These live in Core or reviewed commands and were not traced line by line.
- Cash mode actual-spending chart and capacity rule: NativeCashBudgetDetail has no chart hit for `Chart|NativeBudgetBar`, but I did not read nested views.
- Item 29, Item 34, and Item 35 as stated.
- Hidden-amount and read-only behaviour was not audited per screen.
- Handoff lines were read with a 420-character cut per line, so ends of very long lines were not seen.
- The upcoming-calendar.html file itself was not opened; the calendar review used the handoff.
- Purchase decisions, trips, and Capital account settings belong to other lanes.

## Capital and life tools


Scope: docs/design/mockups/root-screens.handoff.md 2405-2525, 3119-3134, 3394-3402; root-screens.html lf* code (lines 21162-21400) and screenCapital (4545-4570). Native: CapitalRoot, Capital, Life, Converter, Planning goal views, Overview capital and trip views, Application, Core, Persistence, Integrations. Nothing built or run.

Key: H = handoff line; html = root-screens.html line.

### Gaps

| Gap | Class | Severity | Mockup | Native evidence |
| --- | --- | --- | --- | --- |
| Interest-bearing debt: rate, day-count basis, opening fees, minimum payment, priority, pause dates, linked account | UI: PARTIAL; Core exists | High | H2431-2436; html 21202 | NativeDebtForm.swift:116-121 offers only "Interest-free"; :185-188 sets `.init(accrual: .interestFree)`. NativeDebtPreparation has no such input |
| Debt payoff: snowball, avalanche, numeric priority, schedule, payoff story, retained plan with source changes | LOGIC-ONLY | High | H2433-2437, H3123 (story page); DESIGN.md:43; html 21215, 21226 | Core DebtPayoff*.swift only; "payoff/snowball/avalanche" 0 hits in UI, Application, App |
| Debt detail: next planned payments timeline and next-payment row text | MISSING | High | H3123 | NativeDebtDetail.swift:25-56 has balances, Edit, Record repayment, Repayments only. CapitalRoot.swift:36-38 row shows name only |
| Debt waiver, dated fee, dated term change, settlement reversal | LOGIC-ONLY (waiver, fee and terms models); reversal MISSING | High | H2431-2433; html 21210 | "waive" 0 hits in UI/Application; "reverse" 0 hits in NativeDebt*; LedgerCommand.swift:3-28 has reviewedDebtSettlement but no debt reversal |
| Capital root lead: net worth hero, Estimate/Incomplete with basis, Add rate/Add price, balance bar, Assets/Liabilities figures, history chart | UNREACHABLE from Capital (exists under Overview) | High | html 4553-4560; H3396 | CapitalRoot.swift + NativeAccountList.swift:24-26 render header, then Accounts. Bar and chart appear only in NativeOverviewCapitalDetail.swift:81-100 through OverviewRoute |
| Noncash assets and liabilities editor: value type, dated manual valuations, source, freshness, inclusion, same economic position | MISSING for liabilities and for the valuation-record model; PARTIAL for assets | High | H2447-2449; html 21278 | "Asset valuations", "Same economic" 0 hits. LedgerCommand has no valuation record. A property or vehicle can be approximated as a holding (NativeInvestmentForm.swift:131-132) with a unit price. No liability path |
| Account menu: archive and restore, include in totals, add currency unit, reconcile | MISSING for archive, restore, totals, reconcile action; add unit not found | High | html 12397-12404 | "Archive account", "includeInTotals" 0 hits in UI, Application, Core. NativeAccountList.swift:250-258 exposes Edit only. Reconcile hits are a row label (NativeTransactionRow.swift:126) and unrelated session or notification functions. Add unit: no action on an account found; setup adds accounts |
| Portfolio review: allocation targets, current vs target weights, adjustment estimates | MISSING | High | H2445-2447; html 21253, 21400 | allocationTarget/targetWeight 0 hits in UI, Application, Persistence; 1 model hit in Core |
| Growth assumptions and capital growth scenario | LOGIC-ONLY | Med | H2447-2449; html 21274-21280 | CapitalGrowthModels.swift in Core only; 0 hits outside Core |
| Stock split, quantity correction, distribution actions | LOGIC-ONLY (Core models and CorporateLotAdjustment) | High | H2441-2442; html 21257-21262 | NativeInvestmentDetail.swift:271,278 has Record buy and Record sell only; distribution 0 hits in UI/Application |
| Price history, explicit quote selection, price freshness setting | PARTIAL | Med | H2443-2444; html 21286 | NativeInvestmentDetail.swift:163-211 shows selected price and add/edit only, no quote list. `maximumAgeBySource` passes through unchanged (NativeInvestmentPricePreparation.swift:55). No freshness field |
| Include-in-net-worth control, linked position account, image for holdings | MISSING | Med | H2445; html 21253 | no such field in NativeInvestmentForm or NativeInvestmentMetadataForm (inclusion hits are budget and transaction files) |
| Retained snapshots with inputs and source changes | PARTIAL | Med | H2448-2449 | Monthly points are recomputed from the ledger (NativeOverviewCapitalProjection.swift:97-107); no stored snapshot with retained inputs was found. Chart, range, list and detail do exist |
| Capital basis page (economic positions, incomplete banner, routes) and valuation-basis sheet | PARTIAL | Med | html 21288, 4555 | "Capital basis", "Valuation basis" 0 hits. Nearest: "Review capital sources" at OverviewRouteView.swift:107-117 and NativeOverviewCapitalSources |
| Capital root structure: share tracks, Assets/Liabilities groups, section totals, row amounts for debts and holdings | PARTIAL | Med | html 4562-4569; H3123-3124 | CapitalRoot.swift:28-82 rows are name-only NavigationLinks in "Personal debts" and "Investment holdings" |
| Jobs and shifts: terms, shifts, overlap refusal, estimates, receipts, purchase-hours basis | LOGIC-ONLY | High | H2455-2462, H3281, H3342; html 21313-21336 | Core Life/Work*.swift only; 0 type references outside Core. NativeOverviewWorkInsightEditor gives an hours figure from typed inputs, not job records |
| Habits: schedules, baseline, avoided/consumed/unknown, pauses, streak, avoided cost, corrections | LOGIC-ONLY | High | H2484-2491; html 21379-21386 | Core Life/Habits*.swift only; "habit" 0 hits in UI, Application, Persistence, App |
| Owned items and warranties: proof, terms, days left, reminders | LOGIC-ONLY | High | H2493-2501; html 21386-21389 | Core Life/Warrant*.swift; OwnedItem and WarrantyTerms 0 references outside Core |
| Goal fields: starting funds, linked savings account, image, recurring contribution, minimum reserve, protected assignments | IMPLEMENTED (2026-11-11) | High | H2414-2417; html 21162 | NativeGoalForm: savings account, minimum reserve, monthly contribution (exclusive with the deadline); NativeGoalDetail shows them; image through NativeOwnerImageSection; protected toggle and starting funds through the goal assignment. Tests: NativeGoalFieldsTests |
| Goal contributions: withdrawal, linked two-account transfer, recurrence suggestion, reversal with reason, contribution history | IMPLEMENTED (2026-11-11) | High | H2416-2419 | NativeGoalContributionSection: history, Withdraw, Reverse with reason (Core reviewedGoalRelease), monthly suggestion accepted once by the assignment month; linked transfer and assignment in one command (Move from). Tests: NativeGoalContributionTests, NativeGoalLinkedTransferTests, aGoalReversalAndItsReasonSurviveRestart |
| Business tax: user rate and basis, tax rule period, tax base, ineffective-period gap | REMOVED (owner decision 2026-11-11) | Med | H2466-2471; html 21348 | No business tools in the app or the mockups (docs/product-decisions.md) |
| Business unpaid requests (invoices), receive request, period summary dates | REMOVED (owner decision 2026-11-11) | Med | H2466-2467; html 21357 | No business tools in the app or the mockups (docs/product-decisions.md) |
| Client edit keeping allocation references | REMOVED (owner decision 2026-11-11) | Low | H2470-2471; html lf-client-edit | No business tools; the client payee role is removed |
| Weekend window to linked goal and habit context | IMPLEMENTED (2026-11-11) | Low | H2489-2491 | NativeWeekendWindowPage: Goal and Habit pickers and rows; restore drops an unkept goal. Tests: NativeWeekendLinkTests, SwiftDataLifeBookStoreTests |
| Trip plan by category with spent per category | IMPLEMENTED (2026-11-11) | Med | html 7351 | NativeTripCategoryPlanSection on the trip page: Budget by category, spent of planned, Other categories; editor sheet. Tests: NativeTripCategoryPlanTests, NativeOverviewStoreTests |
| Automatic rate sources (NBG, ECB, CBR on/off) and provider fetch | LOGIC-ONLY | Med; needs external service | html 8266-8271; H698-700 | FXLiveProviders.swift has no callers in Sources or App; 0 FXSource hits in UI. Converter uses saved or entered rates only. The mockup rate table is a session simulation; the native boundary exists |
| Life-tool activity fallback copy | Not a gap | Low | H2481, H2491 | Mockup accepts no ActivityKit here; in-app views exist. Native Live Activity exists for trips only |

### Implemented and reachable

- Accounts on Capital: list, detail (ShellRouteView.swift accountUnit route), Add account, correction with save through ledger.
- Debt create/edit (interest-free) and repayment with principal, interest, fee split and overpayment confirmation; ledger.commit at NativeDebtForm.swift:223 and NativeDebtRepaymentForm.swift:252.
- Investment holding create, opening correction, metadata, ownership percent, precision, symbol, kind, optional unknown cost.
- Buy and sell with FIFO, average and selected lots, cash link, trade history, reversal with reason (NativeInvestmentReversalForm.swift:177).
- Manual unit price add/edit with origin, date, source facts.
- Net worth history chart, range control, two-point comparison, Snapshots list, snapshot detail (Overview route), computed from real ledger (NativeOverviewCapitalSources.swift).
- Life tools hub reachable from Capital and Planning; persisted through SwiftDataLifeBookStore.
- Shopping lists, items with discount, tax and category, checkout to a ledger expense, retry, reversal.
- Weekend windows with a goal and a habit; trips with a budget plan by category.
- Wishlist states through Plans (Plans pages; not traced deeply here).
- Converter from Settings and Trip page; manual and entered rates, cross rate, age warning.
- Trips: editor, close/reopen, link records, people, shared balance, settle up, travel currency.

### Not verified

- Nothing built or run; runtime routes and VoiceOver unseen.
- Whether deleting a settlement's event through Transactions or Trash acts as a reversal path.
- Goal, wishlist and plan behaviours were sampled, not traced line by line.
- Entry-level "Open converter" (H760) not traced.
- Core-only models were confirmed by absence of type references; the models themselves were not reviewed.
- Bank deposits and installments have Core engines; the html "installment" matches belong to purchase financing (html 21545), not a Capital workflow. No gap is claimed.

## Analytics and purchase decisions


Date: 2026-11-05. Revision: main at 7506a713. Static analysis only. Nothing was built or run.

Reachability root: `App/NativeAppView.swift` -> `Sources/VeyrandiUI/Shell/DestinationStack.swift:32` (`AnalyticsRoot`) and `Sources/VeyrandiUI/Shell/ShellRouteView.swift`.

### Summary

The native Analytics root is three items (`Sources/VeyrandiUI/Destinations/AnalyticsRoot.swift:7-16`): a header, `NativeCashFlowPanel`, and two story rows. `AnalyticsRoute` has only `askAI`, `historyRun`, and `monthStory` (`Sources/VeyrandiUI/Shell/ShellRoute.swift:4-9`). The Over time chart, the Flow diagram, and the category report exist and work, but only under the Overview stack. The Analytics root does not link to them.

Purchase decisions is a substantial, persisted feature in `NativePurchaseBook` (SwiftData). It has one entry, a Planning row. It does not connect to plans: Core has no `PurchaseDecision`, and no plan, forecast, or record detail reads a wait or a review.

The Places report has no native UI: there is no `import MapKit` in Sources or App. Statistical facts have Core engines only, with no callers outside Core.

### Gaps, ranked

| # | Gap | Class | Severity | Mockup evidence | Native evidence |
| --- | --- | --- | --- | --- | --- |
| 1 | Analytics lead: period stepper, Week / Month / Year control, expense hero, scope caption, full category breakdown. Native has From/Through date pickers, which DESIGN section 5 reserves for Filters | MISSING | High | root-screens.html:4619-4626; html 6786; spec/05:178 | AnalyticsRoot.swift:7-16; Finance/NativeCashFlowPanel.swift:44-50. `rg 'Text.shell("Week")'`, `By week`, `By day` found nothing in Analytics |
| 2 | Places report: map with amount pins, place card, list equivalent, filters, Not on the map, location button, Places row, More menu item | MISSING (Core `Place`, `GeoLocation`, and the event annotation exist, so the data contract is there) | High | handoff 1758-1775 | No `import MapKit` in Sources or App; `rg PlacesReport|Places` has no report; Core/Domain/Life/Contexts.swift:98,115; Core/Domain/Ledger/LedgerEvent.swift:67. `Place` in UI/Application appears only in entry recents and metadata preparation |
| 3 | Personal facts: hub, comparison profiles, income and wealth position, population reach, cost context, feed, retained facts, favorites, Trash, topics, privacy and share preview (`sa-*` routes) | LOGIC-ONLY (engines) / MISSING (flows) | High | handoff 2719-2739, 3141; html 22136 | Core/Domain/Analytics/StatisticalComparisonEngine.swift, PopulationReachEngine.swift, DistributionThresholds.swift, StatisticalMetricContract.swift have no caller outside Core. `Personal facts`, `Statistical sources`, `Income distribution` are not in Sources or App. Only UI/Data/NativeDataRestoreRetainedFacts.swift touches retained facts, for restore |
| 4 | Statistical source lifecycle: contract, retrieve or import, validation, activation, revisions. Mockup is a session simulation; this legitimately needs an external service, but no native boundary exists | MISSING | Med | handoff 2723 | No statistics adapter in Sources/VeyrandiIntegrations by `rg StatisticalSource`; Core/Domain/Integration/StatisticsRecords.swift is the data shape only |
| 5 | Cash flow report in Analytics: Over time and Flow component in the report, scope follows the period, By week / By day. Native panel shows the difference card and a sources list only | UNREACHABLE (from Analytics); working under Overview | High | handoff 3139, 3143; html 3888, 4629 | NativeCashFlowPanel.swift:52-62 (`default: showSources = true`); charts used only in Overview/NativeOverviewCashFlow.swift:83-110 |
| 6 | Categories report: report row, share strip, Filters with chips (period, account, category), By account drill-in | PARTIAL in Overview (`categories(Scope)`, share strip); filters and By account MISSING; UNREACHABLE from Analytics | High | html 7862-7909, 4630, 5481 | Overview/NativeOverviewCategories.swift:36; `rg 'By account|Categories report|Filters'` in Overview, Finance, Destinations found only Transactions filters |
| 7 | Week over week card and sheet: sentence, largest category change, two week totals, basis line, category contributions, per-category detail, Compare periods menu item | MISSING in UI (a weekly change exists in Application) | High | handoff 3142; html 4579-4612 | `rg 'Week over week|Compare periods|contribution'` in UI and App found nothing relevant; Application/Overview/NativeOverviewReportProjection.swift:84-94 computes `comparisonPeriod` and `change`; `rg comparisonPeriod|previousTotal Sources/VeyrandiUI` is empty |
| 8 | Insights section in Analytics: lead fact card, Subscriptions a year, Personal facts row, New dot with count, insight pages with basis and limit | MISSING in Analytics. Overview has the work card only | High | handoff 526-530 table; html 7591-7683 | AnalyticsRoot.swift has none; OverviewContent/NativeOverviewInsightSection.swift only on Overview (`NativeOverviewScreen.swift:188`) |
| 9 | Reviews to answer and Purchase patterns in Analytics of each space (owner decision 2026-10-16) | UNREACHABLE (from Analytics); reachable from the Planning hub only | High | handoff 3344; spec/07 line 39-41 | `rg` for purchase views outside UI/Purchases: only PlanningRoot.swift:67 and the route |
| 10 | Purchase and plan integration: Skip or Buy now creates a purchase plan with a decision; Plans view Waiting; plan detail Wait section and Purchase decision; Check / Decide / Extend / Buy from the plan page; Reopen | MISSING | High | handoff 2643-2645, 3276; screen.md Waiting list; html 21595 | Core has no `PurchaseDecision` (`rg` empty); NativePurchaseCheckForm.swift:155-161 appends a standalone `NativePurchaseWait`; `rg \.waits` hits only UI/Purchases; `rg Reopen` empty |
| 11 | Pay in parts is a preview only: Save installment plan, plan stages in the forecast, price counted once, Record payment with principal settlement plus separate fee/interest; weekly and custom dates | LOGIC-ONLY preview / MISSING | High | handoff 2652; screen.md Check | `NativePayInParts` used only in UI/Purchases check form and lines, the book, the wire book, and NativePurchaseCheck; schedule is monthly (`Stepper ... monthly payments`, NativePurchaseCheckLines.swift:31; NativePayInParts.swift:91) |
| 12 | Buy now path: match candidates first, then Add new with a filled Expense form. From the check, native writes a `bought(event: nil)` wait. From the decide sheet, candidates or "Bought, no record yet" with no Add new | PARTIAL | High | handoff 2645; README rules; screen.md Decide | NativePurchaseCheckForm.swift:93; NativeWaitDecisionSheet.swift:121-127; `rg 'Add new|\.add|present\(' NativeWaitDecisionSheet.swift` empty |
| 13 | Check a purchase entries: Add chooser Plan ahead, Plans empty state and menu, plan detail, Share sheet with name and link | MISSING | High | handoff 2643; screen.md Entry points | `rg 'Check a purchase'` outside UI/Purchases: none. Only NativePurchaseDecisionsPage.swift:21 |
| 14 | Record detail surfaces: match card (Confirm / Not this, variance), Worth it? and Return by on the record, draft review match card | MISSING | High | handoff 2645, 2646; screen.md Outcomes, Review | `rg 'Matches waiting|Worth it\?|Return by|Not this'` outside UI/Purchases: none. Reviews exist only in the hub section |
| 15 | Work-time comparison: viewer's jobs and bases, reference hours or observed shifts, accepted purchase or plan as cost with refunds, missing-input fix routes, Uses your own jobs and pay. Native takes typed name, cost, net pay, hours, and period | PARTIAL | High | handoff 3059-3065, 3341-3342; spec/07 owner decisions | Application/Overview/NativeOverviewContent.swift:60-73; OverviewContent/NativeOverviewWorkInsightEditor.swift:121-134; Core/Domain/Life/Work.swift and WorkPayCalculation.swift are not read by it. `rg 'Uses your own jobs|Comparison inputs'` empty |
| 16 | Work-time comparison entry in Planning of each space, default cost from the space's first priced plan, Viewer read-only inputs | MISSING | Med | handoff 3340-3343 | `rg 'Work-time comparison'` empty; route `overview(.workInsight)` only from the Overview block |
| 17 | F-267 Check a purchase App Intent with snippet; App is opened recipe; Shortcuts and Wallet page | MISSING | Med | handoff 2650; screen.md System surfaces; html 21598 | App/SystemSurfaces/Intents holds budget, category, and subscription intents only; `rg 'CheckPurchase|App is opened'` empty |
| 18 | Goal delay line always unavailable. Rule: price over goal saving rate, "Bike: 9 days later" | STUBBED by a fixed gap | Med | calculation-rules.md:34-37; screen.md Effect | NativePurchaseCheck.swift:157-158 `goalDelay: .unavailable(.noGoal)`; NativePurchaseCheckLines.swift:57,220 |
| 19 | Pay basis for the Work hours line comes from a typed `payPerHour` in Patterns settings, not the earnings basis; fix actions Set a budget and Set a pay basis absent (only Add a rate is wired). Hours bar and "Shown in money terms" absent | PARTIAL | Med | calculation-rules.md:40-44; screen.md Unavailable line; spec/07 2026-10-15 | NativePurchasePatternsPage.swift:155; NativePurchaseCheckLines.swift:219-220 (text only); `rg 'Set a budget|Set a pay basis|Shown in money terms' Sources/VeyrandiUI` empty for buttons and qualifier |
| 20 | Wait by price editor per space (owner decision 2026-10-16). Tiers are a fixed constant; commitments can only lengthen waits | LOGIC-ONLY fixed / MISSING editor | Med | handoff 2648, 3344; spec/07 line 39-42 | Application/Purchases/NativeWaitTiers.swift:7; `rg -i tiers Sources/VeyrandiUI` empty |
| 21 | Planning block Waiting (up to 3 rows, empty copy), Outcomes, Not spent and Moved to goals on the Planning lead; hub state line | PARTIAL: figures and list live inside the hub. Planning shows one link with a Wallet count | Med | screen.md Waiting, Outcomes; html 21598, 21607 | PlanningRoot.swift:67; NativePurchaseDecisionsLink.swift; NativeWaitingListSection.swift:19-41 |
| 22 | Notifications open the matching sheet; wait ended notice. Purchase reminders carry no link and have two kinds; the app does not route the tap to a sheet, and foreground banners are limited to upcoming-due | PARTIAL | Med | screen.md Entry points | `rg userInfo` in Integrations/Notifications/UserNotificationsPurchaseReminderCenter.swift empty; Application/Purchases/NativePurchaseReminders.swift:6; App/SystemSurfaces/SystemSurfaceLinkInbox.swift:29-38 |
| 23 | Patterns rows and Small purchases link to records; Insight card ("n of m purchases after 22:00 marked not worth it") | PARTIAL: `records` is computed but not routed | Med | handoff 2647; screen.md Patterns | NativePurchasePatternsPage.swift:22-27, 86-99; NativePurchasePatterns.swift:21,36 |
| 24 | Similar purchases opens Transactions with that filter. Cap crossing links records and names actual or forecast | PARTIAL | Med | screen.md Effect; handoff 2648 | NativePurchaseCheckLines.swift:124-140 (text only); NativeCommitmentsSection.swift capStatus (links not seen) |
| 25 | Allowance line "62.00 -> 53.00 a day" and "Short by"; native shows only the after value | PARTIAL | Low | calculation-rules.md:28-31 | NativePurchaseCheckLines.swift:106; NativePurchaseCheck.swift:55 |
| 26 | Read-only space: no editor controls for a Viewer in check, waits, reviews, rules, challenges | PARTIAL (no guard found) | Med | handoff 2654, 3343 | `rg 'isReadOnly|canEdit|readOnly|viewer'` in UI/Purchases and Application/Purchases: zero. Shared space roles belong to another lane, not traced |
| 27 | Check form: Link or note field; product link from Share. Reason chips at wait start and decision | PARTIAL: Wait form has one free-text Note; Check has none | Low | screen.md Check, Decide; handoff 2644 | NativePurchaseCheckForm.swift:58-84; NativeWaitForm.swift:20,99 |
| 28 | Commitments under Settings > This space; challenge page with source records, day states, tag scope, edit. Native has inline sections, counts, and create or delete; scope is category or payee | PARTIAL | Low | handoff 2648-2649; screen.md Challenge | NativeCommitmentsSection.swift; NativeChallengesSection.swift:47,58-82; NativeSpendingChallenge.swift:10-11 |
| 29 | Wallet tap feedback after the tap: allowance line, envelope effect in the reply. Reply states merchant and amount only; envelope line appears in the hub | PARTIAL | Low | handoff 2651; screen.md System surfaces | App/Purchases/RecordWalletPaymentIntent.swift:27-40; NativeWalletEnvelopeLine.swift:22-24 |
| 30 | Month story: coverage proof, Days covered row, Cash flow row, Week with the most expense row linking; a rate gap replaces the whole story with one line | PARTIAL | Low | handoff 527-528; html 7831, 7846-7855 | Story/NativeMonthStoryProof.swift:16,60,91 (no coverage track); NativeMonthStoryBody.swift; NativeMonthStoryPage.swift:56-57 |
| 31 | Story row subtitle; Trips and events row in Analytics Reports. Trip pages exist under Overview. The mockup row is inert | UNREACHABLE (from Analytics) | Low | handoff 1762; html 4632-4633; spec/03 line 11 | Overview routes `trips`, `trip`; Story/NativeStoryRows.swift:21-33 |
| 32 | Saving-time and repeated-cost equivalents (F-145, F-146) | MISSING in UI. `FinancialEquivalent` use found only for work hours | Med | docs/insights/README.md fact table | `rg FinancialEquivalent` -> Core model, NativeOverviewContent.swift, NativeOverviewInsightSection.swift only |
| 33 | Too little chart data in report owners: the Analytics report has no chart, so its sparse states do not apply there; zero-record Add a record action for the cash chart was not found | PARTIAL, low confidence | Low | handoff 3101-3105; html 3903 | NativeOverviewCashFlow.swift has `.addTransaction` through the difference card; `rg 'empty|No records'` in chart files weak. Not rendered |

### Fully implemented, reachable, and persisted

- Over time daily chart under Overview: average rule, outlier clip, income dots, future stubs, selection with parts, Show operations, day list, Reduce Motion aware (`Overview/NativeOverviewDailyChart.swift`, `NativeOverviewCashFlow.swift`).
- Flow diagram under Overview: bands, Shortfall, Difference, hidden mode, category routes, Show flow as a list (`Overview/NativeOverviewFlowChart.swift`).
- Cash flow panel in Analytics: exact report, conversion and hidden handling, source records open record pages (`Finance/NativeCashFlowPanel.swift`).
- Month story: last and current month rows, cover, paragraphs, three proof visuals, source rows, hidden and no-record lines (`Story/`).
- Work card in Overview: hours bar, manual inputs, save conflict recovery (`OverviewContent/`).
- Purchase check lines: envelope, allowance, hours, similar, yearly, commitment wait, pay-in-parts preview, missing-rate fix (`Application/Purchases/NativePurchaseCheck.swift`).
- Waits: fixed end date with time zone, desire ratings, extend, ready state, early decision, candidate confirm, variance from last price.
- Move to goal: opens the reviewed goal flow; records the moved figure only after a saved allocation (`NativeMoveToGoalSection.swift:72-105`).
- Worth it? reviews, return date with reminder, refund through the ledger, review reminders through UNUserNotificationCenter (`NativePurchaseReviewSection.swift`, `NativeRefundSection.swift`).
- Patterns groups with the five-answer gate; small purchase count and total.
- Commitments with 48-hour loosening, pending change, cancel; challenges with Over, Unknown, On track from actuals and drafts.
- Wallet capture: App Intent into an inbox, confirm into a saved expense, reject.

### Not verified

- Nothing was built, run, or rendered. All claims about charts, motion, VoiceOver, and layout are from source.
- Save paths were read at the session and form level; each persistence wire mapping was not traced field by field.
- Shared-space role enforcement in purchases: searched by name only.
- `NativeDataRestoreRetainedFacts.swift` was not read in detail.
- Ask AI and Analysis (consent, history runs) were treated as another lane.
- Native cap status links and full challenge editing were scanned, not read completely.
- The `Status: Planned` lines in docs/purchase-decisions are stale against the code.

## Ask AI


Static analysis only (2026-11-05, main at 7506a713). Nothing was built or run. H = docs/design/mockups/root-screens.handoff.md.

### Central finding

The mockup Ask AI is a conversation: composer, free question, sentence claims, citations, change preview, threads.
Native Ask AI (Sources/VeyrandiUI/Destinations/AskAIPage.swift, reached from Analytics toolbar via Chrome/ContextItem.swift:27 and Shell/ShellRouteView.swift:14) is a bounded form titled "Account summary":
choose accounts + balance date + one of 4 fixed questions (NativeAnalysisQuestion: overview, missingBalances, deficits, spending) + consent toggle -> "Reviewed account facts" -> Generate -> facts rendered from Core.
The model only receives fact ids, kinds, ranks and returns grouped ids (NativeAnalysisModels.swift:102-140; NativeAIRoutes.swift:61-81 "Do not calculate, invent facts, or write prose"). It can write no prose and no number.
This boundary is a real architecture, tested and privacy-stronger than the mockup (no amounts or names leave). It also makes most mockup answer behaviours inapplicable until a decision is made. A product decision is needed: extend the fact-selection design to free questions, or add a prose + validation contract. docs/ai/README.md and DESIGN section 7 describe the conversation, so the mockup is not superseded.

### Gaps

#### High
1. Free question, composer, conversation page layout. MISSING. H522-537 (Ask AI page row), H3140 (AS-3), H3442-3451. No TextField or composer in AskAIPage.swift or Analysis/ (rg composer|freeText|questionText|TextField: none). Only menu of 4: NativeAnalysisReadinessSection.swift:105-127, NativeAnalysisModels.swift:5.
2. AI change preview and Apply (large sheet, include/exclude, edit category, per-row Saved / Not saved / Not changed, Done, conflict validation). LOGIC-ONLY, Core only. H1923-1949, H3232, H3485-3491; DESIGN section 7 "AI change preview"; acceptance flow spec/14 line 18. Core has AnalysisProposal, ProposedChange, ProposalTerms (AnalysisRecords.swift:247-300), tested in Tests/VeyrandiCoreTests/Integration/AnalysisProposalTests.swift. No reference from Application, UI, Persistence, Integrations or App. Footer on AskAIPage says the summary "cannot change records" (NativeAnalysisReadinessSection.swift:52).
3. Follow-up threads (same-scope follow-up, new thread on changed scope/route/model/source). MISSING. H2707, service-models spec line 570-576. Core AIConversation is 1:1 with run (NativeAnalysisConsent.swift creates a new one per request). rg follow.?up|ConversationMessage|AITurn|thread in UI, Application, Persistence, Core: none relevant. String catalog: no "Follow".
4. Evidence-linked claims and citations: claim sentences, citation chip with number, inline top 3 rows, Show all, Evidence sheet, Show records, strip in category Evidence. MISSING as such; PARTIAL evidence for spending. H1334-1345, H3161, H3514-3522. rg citation|Evidence:|Show all|Show records in UI: none for AI. Native spending rows open their records (NativeAnalysisSpendingResult.swift:152). Balance facts have no source path.
5. Periodic review (policy, cadence, consent expiry, allowance, pause/resume/revoke, manual generate, coalesced missed periods, private notification). MISSING. H2711, H3140, service-models "Bounded periodic review policy". rg PeriodicReview|ReviewPolicy|periodic: only an unrelated TimelineView in NativeCaptureVoiceInput.swift. Needs background execution in native; no boundary exists.
6. Data scope sheet (capsule; period week/month/last month/year; spaces; currency all/EUR/GEL; domains; left-out group; scope key; earlier-scope banner). PARTIAL. H1338-1340 (B7). Native inline: account toggles, balance date, spending period (AskAIPage.swift:166-185; NativeSpendingPeriodChoice). One space only, no domain choice, no currency choice (reporting currency from Settings), no left-out list. String catalog: no "Data scope".
7. Request review envelope for Ask AI (one sentence, Sent/Not sent ledger, fact bar, Where it goes, Question, Cost, Choose another route, Send). PARTIAL. H1310-1314, H3467-3473. Native review is "Reviewed account facts" list, consent toggle, footer sentence, estimate (AskAIPage.swift:93-114, 186; NativeAnalysisConsent labels in NativeAnalysisSpendingResult.swift). The full envelope exists for capture only: Capture/NativeCaptureSendReview.swift with NativeCaptureEnvelope (Application/Capture). Not reused here. No Not sent counts, no payer/recipient group beyond one sentence (ReadinessSection:15), no route choice. Note native sends less than the mockup (ids only), so the envelope wording must follow the real payload.
8. Unknown charge recovery. MISSING for receipt lookup; PARTIAL text. H2709, service-models "Usage and uncertain charges". Text only: "The request may have been charged." (ReadinessSection:93). Adapters read requestID (OpenAIResponsesAdapter.swift:68, AnthropicMessagesAdapter.swift:53, OpenRouterChatAdapter.swift:67, NativeAIStructured.swift:115) but it is not persisted: AnalysisWireRecord stores tokens, reported cost, failure only (AnalysisWireRecord.swift:99-101). No lookup call. Failure records hold no attempt usage, so no estimated / reported / unknown settlement line. Core UsageRecord (AnalysisRecords.swift:329) is unused outside Core.
9. Analysis runs management: Save/dismiss, export disclosure, local 30-day Trash, restore, delete. MISSING. H2707, spec line 570. No delete, trash, retention or export in Persistence/Analysis or Application/Analysis; SwiftDataAnalysisHistoryStore has only records and save (108 lines). Runs persist forever, no per-run removal.

#### Medium
10. Run detail inspection (question, scope, cutoff, conversation, model, profile, payer, recipients). PARTIAL. H2707; spec scenario "scope, cutoff, profile/model, result and usage are inspectable". NativeAnalysisHistoryDetail + DeliverySection show facts, balance date (balance questions), status, failure, usage (NativeAnalysisResult.swift:40-48, 83-92). No model, provider, payer, recipient, selected accounts or question, though the wire stores model and provider.
11. Run phases and Thinking Orb in Ask AI. MISSING in this surface. H439, H1316-1318, H3160, H3402-3409, H3502-3509. Ask AI uses a plain ProgressView and one sentence (AskAIPage.swift:142-160). ThinkingOrbStatusRow is used only in capture (NativeCaptureFlow.swift:323) and the DEBUG gallery. Session has only isRunning (NativeAnalysisSession.swift:21), though AnalysisRunState has preparing/authorized/generating/provisional. No phase text, no accumulated line ("Read 23 records · Sent to OpenAI · Checking 2 amounts"); StatusRow accepts one label, not facts.
12. Provenance footer ("Checked against N records · route", draw-once check). MISSING. H3426-3434. rg "Checked against": none. "Saved in analysis history" is the only status line (NativeAnalysisResult.swift:112).
13. Details: assumptions, warnings, coverage, model identity, cutoff. PARTIAL. H1342, H3161. Native: period line, approximate warning, converted note, missing balance rows, balance date (NativeAnalysisSpendingResult.swift:18-30). No Details disclosure, coverage rows, or model identity. Spending shows no cutoff line beyond the period.
14. Suggested questions computed from the scope (with sticker chip, hidden variants). MISSING. H3442-3451. Depends on 1. The fixed menu is static.
15. Spoken question. MISSING. H3541-3552; owner decision DESIGN section 7 (2026-10-17). Capture voice exists (Capture/NativeCaptureVoiceInput.swift), no question mode. rg Ask by voice|VoiceSheetMode: none. Depends on 1.
16. Stale result "Ask again" and renewed review. PARTIAL. H1800, H1342. "Records changed after this request" is shown (NativeAnalysisResult.swift:82,103); immutability is real. Only action is "New account summary" which clears the form (AskAIPage.swift:128-140); it does not re-run the retained request context. Not offered in history detail.
17. Model/profile detail: capability detail, Use this model, account/workspace, retention + validation facts, catalog vs permission. PARTIAL. H2708, spec "Explicit model capability and profile review". Native: searchable list with structured-output filter, price, retention tag, updated time, stale note, key replace/remove, retention section, Use (AI/NativeAIModelPicker.swift, NativeAISettings.swift:144-340). Absent: capability page, context size, validatedAt display (only set in session:125, no UI), workspace, explicit payer detail. Core ModelCapability is unused.
18. Retired/stale/changed model blocks before send. PARTIAL. H2708. NativeAIRouter.readiness (NativeAIRoutes.swift:142-155) does not check catalog presence or staleness; a retired model fails only at provider as modelUnavailable. session.blocker checks key and model presence only.
19. Failure recovery actions. PARTIAL. H1316, H1486, H3528-3535, H2838. All failure kinds have text (ReadinessSection:90-100), but no Try again, Replace the key, Choose another route, or Settings link: only "Check again" (AskAIPage.swift:234). The off route shows text with no route and keeps the form (H2838 asks for a Settings route). No visible retry attempts ("Attempt 2", prior attempt lines). Route line opening AI settings (H3140) absent.
20. Analysis runs link and Settings row. PARTIAL. H3556-3562, H2707, H3140. Native lists history as a section at the end of Ask AI (AskAIPage.swift:124) with status and date only. No "Analysis runs · N" link. No row in Settings > AI analysis (NativeAISettings.swift:27-60). Catalog: no "Analysis runs".
21. Usage and limits. PARTIAL. H2709, H3140. Monthly device totals, estimate, reported/calculated labels work (NativeAIUsageText, NativeAISettings.swift:291; NativeAIMeteredService). Absent: provider limits, period allowance, app-funded quota; only OpenRouter credit left. Limits page ax-limits has no native counterpart. Attempts that fail are not recorded.
22. Reach from a report or card. MISSING. DESIGN section 7 lines 8-9 and "Design default: from a card outside Analytics". Only ContextItem.swift:27 opens the route; RootDestination.swift:50 shows it on Analytics only. Scope inheritance is absent too.
23. Review switch applies to Ask AI; reuse of approval. PARTIAL. H1306, H1488. reviewsBeforeSending reaches capture only (NativeAIRoutes.swift router.current; footer NativeAISettings.swift says so). Ask AI always reviews with a consent toggle per request, so stricter than mockup and safe. No approval reuse.

#### Low
24. Thinking Orb as AI mark: toolbar, AI analysis row, device row. MISSING. Owner decision DESIGN section 7; H3453-3459; H3489. Toolbar uses forbidden "sparkles" (RootDestination.swift:76). Settings link is text only (SettingsSheet.swift:125-131). Device route row has no orb (NativeAISettings.swift:31). A defect against an owner decision, small to fix.
25. Data-path glyphs (lock, arrow.up.right). MISSING. H3456. rg in Capture, Analysis, AI, Destinations: no hit.
26. Orb level input in .listening. MISSING. H3407. ThinkingOrb.init has state, size, isActive only (ThinkingOrb.swift:16). Belongs partly to the voice lane.
27. Refused state with Change scope. PARTIAL. H1318, H1342. .refused is retained but shown as "Analysis failed" (NativeAnalysisResult.swift:110-116). Out-of-authority refusal needs free text (1).
28. Provisional Draft card and Corrected chip. Not applicable today. H1318, H1344, H3507. Native model emits no text or numbers. Becomes required with a prose contract. DESIGN default "amount only after validation" is met.
29. Short route promise rules. Mostly met; banner adds the sentence for all failures incl. key rejected, which H3531-3534 removes. PARTIAL, ReadinessSection:81.
30. ChatGPT plan, Apple Private Cloud Compute, app-funded route. STUBBED, legitimately. H2709-2710, docs/ai/README.md. Static "Not available yet" rows (NativeAISettings.swift:90-115). NativeAIRoute has only off, onDevice, cloud(provider), so no native boundary, no eligibility states, no Ready path. Needs external registration or entitlement; mockup is a simulation.

### Rows closed on 2026-11-11

The owner decision "Mockup gaps in the first release" (2026-11-11, `docs/product-decisions.md`) puts every open Ask AI row in the first release except row 30. Each row below names its code and its check.

- 10. Implemented. The run detail (`NativeAnalysisHistoryDetail`) adds a Run section (`NativeAnalysisRunInspectionSection`) with the question, the accounts, the turn in its conversation, the data date of a run without an answer, the model, the recipient ("Nothing left this device" on the device route) and the payer ("No charge" or "Your <provider> account"). The facts come from `NativeAnalysisRecord.inspection(thread:)`. Checks: `NativeAskAIInspectionTests.runDetail`, UI `testSuggestedQuestionAnswersWithProvenanceDetailsAndARunDetail`.
- 12. Implemented. A checked answer ends with "Checked against N records · <route>" (`NativeAnalysisProvenanceFooter`); N is the records that the run read (`NativeAnalysisPrepared.recordsRead`), and a scope without records has no footer. The checkmark draws once for an answer delivered after the page loaded and stays static on later renders and under Reduce Motion (`NativeAnalysisSession.markProvenanceDrawn`). The model writes no number, so the "Checked and corrected" variant cannot occur. Checks: `NativeAskAIInspectionTests.provenance`, `NativeAskAIPresentationTests.provenanceFooter`, the UI test above.
- 13. Implemented. Each answer has a Details disclosure (`NativeConversationDetailsDisclosure`) with the period, the compared period, the data date, the records read, one row for each Data scope domain, the currency assumption with or without conversion, the warnings (approximate totals, no records, categories not sent) and the model. Source: `NativeAnalysisPrepared.details`. Check: `NativeAskAIInspectionTests.details`.
- 14. Implemented. An empty conversation offers up to three questions from the scope (`NativeAskAISuggestions.compute`): the spending of the period, the category with the largest change (or the largest category when the previous period has no spending), and the subscription charges of the next 30 days. The category and the figure are emphasized; hidden mode keeps the words and drops the figure; a question is sent as its plain sentence without the figure, so a hidden-mode Ask again or export shows no amount, and it turns on the subscriptions domain when it needs it. Checks: `NativeAskAISuggestionTests`, `NativeAskAIPresentationTests.suggestionText`, the UI test above.
- 16. Implemented. A stale answer says "Records changed after this answer…" or "This answer used an earlier scope." (`NativeAnalysisPrepared.staleness`) and the last turn offers Ask again, a new request with the same question over the current records and scope; a cloud route reviews it again. The run detail also offers Ask again (`ShellState.askAgain`). Checks: `NativeAskAIInspectionTests.staleness`, `NativeAskAIPresentationTests.askAgain`.
- 20. Implemented. After a run the Ask AI lead shows the link "Analysis runs · N" under the route line; it opens Analysis runs (`NativeAnalysisRunsPage`). Settings > AI analysis has a History group with the Analysis runs row. The history list left the end of the Ask AI page. Checks: `NativeAnalysisSessionBehaviorTests.runCountAndDeviceReview`, the UI test above and the updated history UI tests.
- 23. Implemented. Ask AI follows the review switch of Settings (`NativeAnalysisModel.reviewsBeforeSending`, read by `NativeAIRouter`). With the switch on, each cloud request opens the review. Each question reads the switch again, so a change in Settings applies at once. With it off, a sent request is an approval (`NativeAnalysisApproval`) that covers later questions on the same route, key, space, accounts, period, currency, domains, language and price date; any change opens the review again. The device route never reviews. Checks: `NativeAnalysisApprovalTests`, `NativeAIRouterReviewSwitchTests`, `NativeAnalysisSessionBehaviorTests.reviewSwitchReadsAgainOnAsk`.
- 24. Implemented. `ThinkingOrbMark` (one static frame of the working orb at 20 pt, in the surface ink, hidden from VoiceOver) marks the Ask AI toolbar button, the AI analysis row of Settings and the On this iPhone route row. No "sparkles" symbol remains in `Sources/VeyrandiUI`. Checks: `RootDestinationTests.askAIMark`, `NativeAskAIPresentationTests.noSparkles`.
- 25. Implemented. `NativeDataPath` gives a data-path line its glyph: `lock` on the device route, `arrow.up.right` on a cloud route. The capture path caption, the capture send review and the Ask AI route lines use it. Checks: `NativeAskAIPresentationTests.dataPathGlyphs`, `ShellSymbolTests.dataPathSymbolLoads`.
- 26. Implemented. `ThinkingOrb` takes a voice level (`OrbVoiceLevel`): it rises to 1 when a word arrives in the transcript and returns to rest in 0.6 seconds. Only the listening wave follows it; Reduce Motion keeps the rest frame. Both voice sheets feed it from `NativeCaptureVoiceRecorder`. Check: `OrbVoiceLevelTests`.
- 27. Implemented. A refused run is kept as refused, shows "Ask AI cannot do that" with "The model declined this request. No records changed.", and its recovery is the Change the data scope action. Check: `NativeAnalysisSessionBehaviorTests.refusal` (existing).
- 28. Implemented. The provisional card has the tag "Draft, not checked" and the line "Amounts show after the check." while the run generates; the delivered answer has no tag and shows the provenance footer. The Corrected chip does not apply: the model names amounts only by value token and the app writes every digit, so the app never corrects a model amount. A reply with a written amount is withheld (`NativeConversationTests.unvalidatedAmountIsRefusedWithNoSentence`).
- 30. Deferred. The ChatGPT plan, Apple Private Cloud Compute and app-funded routes stay later by the owner decision of 2026-11-11; Settings keeps them as routes that are not available yet.

### Fully implemented
- On-device FoundationModels route with readiness reasons and Check again.
- Own-key OpenAI, Anthropic, OpenRouter: Keychain, validate, replace, remove, OpenRouter sign-in, model catalog with refresh and staleness note, Use, off/device/cloud route persisted (SwiftDataAIPreferencesStore).
- Route rows with Recipient and Paid by captions, no automatic route switch, route-changed check before generation.
- Consent, authorization gate, fresh-source validation, access revocation hides results, and no financial write authority.
- Immutable retained runs in SwiftData history, interrupted runs become unknown, history save retry, history detail route, stale marker.
- Cancel via Stop, Canceled. Nothing changed., cancel on background or leaving the page.
- Spending explanation with periods, conversion note, drivers/offsets, all categories, record links, hidden mode masking.
- Estimate, reported/calculated charge labels, monthly device usage totals.
- Capture review envelope (other lane) and orb status row in capture.

### Not verified
Runtime behaviour, UI layout, real provider calls, FoundationModels output, VoiceOver, hidden-mode rendering. Live provider evidence is still open in openspec/changes/verify-ai-entry-and-providers. openspec/specs/app-shell/spec.md:325 still says Ask AI states analysis is unavailable (stale). service-models requirements at 570-612 are scoped to the HTML mockup, so they are not native acceptance. Mockup bodies were read mainly through the handoff; axEligibility, axPolicyDetail and profile sheets only sampled in root-screens.html.

## Settings, connections and services


Static analysis at main 7506a713. Nothing built or run. Handoff = docs/design/mockups/root-screens.handoff.md.

### Gaps (ranked)

| # | Gap | Class | Severity | Mockup evidence | Native evidence |
|---|-----|-------|----------|-----------------|-----------------|
| 1 | Members and sharing: member list, roles, invitation preview, revoke, join by invitation, leave, ownership transfer, shared-space create | LOGIC-ONLY (Core records only; no Application, persistence or UI) | High (if sharing is in first release; DESIGN.md §12 keeps it as a post-setup capability; F-070 status Planned) | 352-353, 1885, 3314; html stMembersPage 8425 | Core/Domain/Integration/IdentityAccess.swift:25,94,147. rg invitation/CKShare/UICloudSharing/member over UI, Application, App: only trip members (NativeTripSharing). CloudKit transport is the private DB (NativeSyncSettings "Your private iCloud database") |
| 2 | Role enforcement and shared access states: Viewer/read-only hides controls, access-change explanation, queued edit retained under Viewer | MISSING | High with #1, otherwise none | 412, 3010-3016 | rg SpacePermission/isReadOnly/accessPolicy/RoleGrant in UI, Application, Persistence, App: no hits |
| 3 | Connections hub and whole read-connection flow: discovery filters, source page, authorization states, account binding, backfill review, lifecycle, pause/disconnect, reconnect, typed history deletion | LOGIC-ONLY | High (needs external source adapters; boundary exists) | 2668-2671; html stConnectionsPage 8391, cn* 21758-21767 | SettingsSheet.swift has no row. NativeConnectorHost (Application/Connectors/NativeConnectorHost.swift:4) constructed only in Tests. App/NativeStoreConfiguration.swift:74 composes SwiftDataConnectorStore only for snapshot provenance. No NativeConnectorRegistry or adapter composed. rg connection in UI/App: only restore text and AI errors |
| 4 | Shortcuts and Siri hub in Settings: install workflow, profiles, history, template import, URL handoff, widget launcher, output and delivery | MISSING UI / Core records unused | High | 2743-2764; html auHubBody 22316 | rg "Shortcuts and Siri": no Swift hit. AutomationProfile, ActionInvocation, ReviewCheckpoint, AutomationOutcome only in Core/Domain/Integration (AutomationRecords.swift:38,90,121,159), SecurityRecords and coverage lists |
| 5 | F-220 write actions: Record expense, income, transfer with explicit book, account and category entities, typed amount, receipts, replay | MISSING | High | 2747 | App intents are only BudgetRemaining, CategorySpending, SubscriptionCount, RecordWalletPayment (draft inbox). App/SystemSurfaces/Intents/SubscriptionCountIntent.swift:34 |
| 6 | F-221, F-222 find actions and scoped entities (records, accounts, plans, goals, budgets, services, due) | PARTIAL | Med | 2748-2749 | Only CategorySpendingEntity (Intents/CategorySpendingIntent.swift:9); three read intents |
| 7 | F-223 to F-237 rest: capture JSON batch, profiles, message/visual capture, checkpoints, rebind, widget launcher, protected execution, undo lifecycle, intelligent, context recipes, planning actions, report export, Run/Edit URL handoff | MISSING | Med | 2750-2764 | Same searches as #4. veyrandi://open only opens surfaces (SystemSurfaceLink.swift:50). F-268 wallet automation is the only real one |
| 8 | Purchases and access: StoreKit terms, purchase, restore, verification, grace/expiry, capability gating | LOGIC-ONLY (EntitlementEvidence in Core) | High for commercial launch; product IDs not configured (product-decisions.md:180) | 2791; html sr-purchases | rg StoreKit/Product.products/currentEntitlements in App, Sources: none. Core/Domain/Integration/ExperienceRecords.swift:137-163. F-088 Planned |
| 9 | Encrypted backup omits attachments; restore cannot return them | PARTIAL | High (silent data loss on restore; mockup requires attachment descriptors) | 2788, 2793 | Application/Data, Persistence/Data: "attachment" only in NativeLocalDataRegistry.swift:62 store name. App/NativeStoreConfiguration.swift:193 opens attachments store separately. Restore review does not warn (NativeDataRestoreReview.swift:107-111) |
| 10 | Sync delivery and recovery detail (F-073): per-operation queue rows, upload versus device acknowledgement, check original upload, storage full, Low Power deferral, key state, enrollment review | PARTIAL | Med | 2787; html srHubBody 22422 | NativeSyncSettings.swift shows count "Changes waiting to sync", Last sync, damaged count, Sync now. NativeSyncStatus at Application/Sync/NativeSyncModels.swift:247 has no per-job state |
| 11 | Sync conflict choice: Keep mine or Keep other, both versions with values | PARTIAL (deterministic resolution, notice with Dismiss) | Med | 356; html stSyncPage 8329-8338 | NativeSyncSettings "Every device keeps the same version. Make the change again"; NativeSyncConflict has only operationID, origin, date (NativeSyncModels.swift:149) |
| 12 | Device list and Remove device | MISSING | Med | html stSyncRest 8344 | rg device in NativeSyncModels: none for device records; no UI row |
| 13 | Sync state banner on roots (Offline, needs review, Details) | MISSING | Med | 416 (2026-10-08 audit); html stSyncBanner 8236 | rg waitingCommands/Offline in UI outside Sync/: no root banner |
| 14 | Background sync: push or subscription trigger | PARTIAL (runs on scene and generation change only) | Med | 2787 | NativeSync.swift:24-38 task trigger; CloudKitSyncTransport has no CKSubscription; project.yml and Info.plist no background modes |
| 15 | Automatic backup (nightly), Back up now and backup status | MISSING auto; manual path is file export | Med | html stSyncRest 8347 | rg BGTask/BGProcessing/.backgroundTask/automatic: no hit. Manual "Create encrypted backup" in NativeDataExport.swift:124 |
| 16 | Replace-current restore with recovery copy | MISSING (new private space only). Mockup marks new book as default | Low | 2788 | NativeDataRestoreReview.swift:107 "This creates private local spaces." |
| 17 | Multi-book snapshot selection | MISSING (current book scope) | Low | 2788 | NativeDataExportSession scope; not traced deeply, see unverified |
| 18 | Space deletion reaches iCloud and other devices; deletion receipts for cloud, provider, device copies; retry and check per copy | PARTIAL (local only and honest about it) | High (user cannot remove iCloud copy from the app) | 368-372, 2789 | NativeDataDeletion.swift text "This removes data only from this device." No zone delete: CloudKitSyncTransport only saves zones (:51); no other delete route |
| 19 | User-owned file sync (F-115) | MISSING | Low (Planned) | 2790 | rg file sync/fileSync/user-owned/F-115: none. Encrypted backup file is the only related thing |
| 20 | Personal data API (F-094): grants, scoped requests, revocation | MISSING | Low-Med (requires a local interface decision) | 2672 | rg "Personal data API": none |
| 21 | Spreadsheet destinations delivery | MISSING | Low-Med (external service) | 2673 | Only CSV cell encoding and CSV import. NativeCSVCell.swift |
| 22 | Provider actions: payment, transfer, exchange grants, mandates, card controls, dispute/refund handoff, financial reconciliation | LOGIC-ONLY (three Core records, used nowhere) | Med (external; session simulation in mockup) | 2688-2692 | Core/Domain/Integration/ProviderActionRecords.swift:49,80,112, referenced only in that file |
| 23 | Capture rows under Connections: Apple Pay status, bank notifications, share sheet | PARTIAL/MISSING: wallet intent exists, no settings row; no share extension target | Med | 363, 8393 | project.yml lists only Veyrandi and VeyrandiWidgets. App/Purchases/RecordWalletPaymentIntent.swift:9. rg "bank notification", "Apple Pay": none |
| 24 | Lock timing picker (Immediately, after delay) | MISSING | Med | 350, 361; html stPrivacyPage 8279; F-077 scope; DESIGN §12 "explains its timing" | AppLockSession.swift:5-7: only disabled, immediate |
| 25 | Hide in the app switcher toggle; independent cover on background | MISSING | Med (privacy) | html stPrivacyPage 8281 | PrivacyCoverPolicy.swift:8 covers only while hidden; lock adds its stage. rg app switcher: none. No toggle. Owner decision 2026-10-08 only sets first stage |
| 26 | Notification kinds: renewals and trial ends, budget alerts, sync problems, monthly review; lead time and time-of-day of upcoming payments; last delivered line | PARTIAL | Med | html stNotificationsPage 8303-8311 | Centers: daily logging, upcoming due, purchase reminder (Integrations/Notifications). NativeSystemSurfaceSettings.swift:42-58 fixed "day before" toggle. rg budget alert/renewal reminder/monthly review: none |
| 27 | Setup: three-step flow with docked button and reason | PARTIAL: currency page, then one form; first run starts in example data with "Start with my data" | Med; confirm whether example is intended | 355, DESIGN §12 | App/NativeFirstLaunchView.swift:88,233; Entry/NativeSetupView.swift works, reached from AppShell.swift:31 |
| 28 | Space menu lists every persisted space and New space; create a space once one exists | PARTIAL: switcher is in Settings > On this device; menu lists current only; create shown only when no books | Med. Multiple books do persist (restore, join kit), so the "one space" gate at 1879 no longer describes native | 346, 1879-1892, 353 | Chrome/SpaceMenu.swift:11-13; NativeLocalBooks.swift:131 `books.isEmpty` |
| 29 | Rename space | MISSING | Low | html stNewSpacePage neighbours; not confirmed as a separate mockup row | rg rename in Data UI and Application: none |
| 30 | More menu root commands: Transactions, Planning, Capital, Analytics sets; Members and Space settings outside Personal | PARTIAL (commands mostly inline; Export records, Export report, Reorder accounts, Add subscription in More absent) | Low-Med | 298-306 | Chrome/MoreMenu.swift holds Hide and Customize only; TransactionsRoot.swift has inline Select, Calendar, Trash, Import. rg "Export report|Export records": none; onMove not on accounts |
| 31 | About (version, privacy policy, licenses), Diagnostics toggle, Setup guides, Help group | MISSING | Med (privacy policy and font licence are store-relevant) | 363; html 8505-8510 | rg Diagnostics, About Veyrandi, Setup guides, Privacy policy: none. What's new exists |
| 32 | Appearance: App icon choice, Haptics switch | MISSING. No haptics in app at all | Med for haptics; Low icon. DESIGN §12 names haptics person-wide; spec 03:87 alternate icons | html 8240-8249 | rg sensoryFeedback/haptic/UI*Feedback/setAlternateIcon in Sources, App: none |
| 33 | Language: Week starts on picker, Date and Amount samples | PARTIAL | Low-Med (design spec 05:82 says person's setting) | html stLanguagePage 8297 | NativeInterfacePreferences.swift holds language, regionCode only. Calendar uses locale.calendar.firstWeekday |
| 34 | Currency: Rate sources selection, Rates in use | PARTIAL: reporting currency, manual rate, converter, rate history work; FX live clients not composed in App | Med | html stCurrencyPage 8269 | rg FX in App: none. Integrations/Exchange/FXLiveProviders.swift exists. NativeCurrencySettings.swift:26-44 |
| 35 | Country comparisons personal fact | MISSING | Low-Med | html 8285 | rg percentile/countryComparison in UI, Application: none |
| 36 | Settings row gaps: Customize Overview, Spending commitments, Import and export under This space | PARTIAL: features exist by other routes | Low | html stRoot 8193-8219 | MoreMenu.swift:27; Purchases/NativeCommitmentsSection.swift; Import in Transactions; Export under "Local data" |
| 37 | Author of a shared record | MISSING | Low until #1 | 3312 | rg Added by/createdBy: none |
| 38 | Local storage full distinct state | PARTIAL: generic save failure retains input | Low | 2786 | rg storage full/outOfSpace: none except NativeDataExport.swift:170 local-storage text |

### Fully implemented (code path traced)

- Settings reach: toolbar avatar and space menu open SettingsSheet (Shell/AppShell.swift:118).
- App lock: LAContext device-owner auth, persisted preference, cover, Lock now, protected-data gate (NativeLockComposition, AppLockSession, LocalDeviceAuthenticator, NativeAppView:147-193).
- Hide amounts in memory, reset at relaunch, per DESIGN §12.
- Lock Screen output, notification amounts, upcoming toggle (SystemSurfaceHost composes session).
- Appearance theme and palette; language and region; entry mode; default account; reporting currency; manual rate.
- iCloud E2E sync: enable, join kit, recovery kit with confirmation, disable; CloudKit plus CryptoKit plus Keychain composed in NativeSyncComposition.
- Encrypted backup, readable JSON, record CSV export with unknown-result check and delivery evidence; restore to private space with recovery code and review.
- Local space switch and delete with review, continuation space, outcome recovery (NativeDataDeletionResult precedes the shell).
- What's new sheet and list; daily logging notifications with time zone follow; first account setup with common currencies.

### Not verified

- No build or run; VoiceOver, Face ID and CloudKit behaviour unobserved.
- Sync coverage of attachments, purchases and life stores in the sync envelope.
- Whether example-first launch and #16, #17, #29 are owner decisions.
- AI analysis page (route review, keys) only confirmed reachable; other lanes own its details.
- State families of other lanes (statistics, charts, capture duplicates, empty context) not re-audited here.

## System surfaces, visuals and iPad


Static analysis only. Nothing was built or run. HEAD at audit: 7506a713 (main).
H = docs/design/mockups/root-screens.handoff.md. W = widgets.handoff.md. CUC = card-use-cases.html.
ME = motion-effects.html. S-n = docs/design/spec/n-*.md. Other lane files: same folder.

Summary: the widget extension, Live Activity, Siri intents, due reminders, the four shader effects, palettes and
hidden mode are real and wired. The large gaps are the iPad workspace, the entity mark family, the calendar tile
language, the card system beyond Overview, and restrained stickers.

### Gaps

| # | Gap | Class | Sev | Mockup evidence | Native evidence |
|---|---|---|---|---|---|
| 1 | iPad Transactions list and detail panes: selected row, opens on newest record, "Select a record", hidden and read-only pane states, record stays selected across rotation | MISSING | High | H1435-1437, H3204; S-11:46 | Shell/DestinationStack.swift:11 NavigationStack only; TransactionsRoot.swift:157 pushes via shell.open. rg NavigationSplitView, "Select a record", detailPane, twoPane: 0 |
| 2 | iPad keyboard: menu bar Actions and Go to (Cmd N, F, comma, [, 1-5), Up/Down in lists; hold-Cmd overlay follows from these | MISSING | High | H1445-1459, H3212; S-11:57 | rg keyboardShortcut, CommandMenu, CommandGroup, .commands, UIKeyCommand, onKeyPress: 0 in Sources and App; App/VeyrandiApp.swift has a bare WindowGroup |
| 3 | Card system beyond Overview: summary sentence with chip on the main budget block, net worth block, trip page, insight detail; Planning lead (hero, caption row, figures row, Cover capsule); entity chip as a title mark on account, category, subscription pages | MISSING | High | H114-124; CUC notes "Summary sentence" line 3152; CUC 1974-1977 | SummaryChip( built only in Story/NativeMonthStoryBody.swift:44 and DifferenceCardContent+Assembly.swift:60; rg HeroFigure, sentence in NativeBudgetDetail, NativeOverviewCapitalDetail, NativeOverviewTripDetail, NativeOverviewInsightSection, CapitalRoot: 0. PlanningRoot.swift:31+ is a list of budgets. See planning-root.md, capital-life.md |
| 4 | Entity mark family: Transactions rows have no mark column at all; Upcoming row uses SF "calendar" without the planned ring; no 56 pt record detail mark; no subscription tile | MISSING (rows), PARTIAL (category rows have a tile) | High | H507-518 | Finance/NativeTransactionRow.swift:48-70 (amount, note, date only); Overview/NativeOverviewSources.swift NativeOverviewUpcomingRow `Image(systemName: "calendar")`; rg CategoryTile, EntityMark, planned ring: 0. Widget side is fine: Widgets/UpcomingWidget.swift:81 isPlanned true |
| 5 | Planning Upcoming week strip of day tiles, range, Expand, agenda day header (date and count chips, day sum) | MISSING | High | H553-560; CUC agenda 2610; S-05:215 | rg WeekStrip, CalendarDayTile, agenda: 0; "Upcoming" absent from PlanningRoot. Same as planning-root.md row 12 |
| 6 | Per-category glyph: Core Category has no glyph, so every tile shows `tag`; widget rows show a generic symbol | LOGIC and UI MISSING | Med | H511; S-16 "category colors on glyphs"; W WC-27 | Core/Domain/Ledger/ClassificationModels.swift:20-26 (no glyph field); Overview/NativeOverviewCategories.swift:66, NativeOverviewTileChart.swift:94; Widgets/CashFlowWidget.swift `symbol: "circle.grid.2x2"` |
| 7 | Even pace: bar tick, chart line, Ahead status in the app, widgets and Lock Screen accessories. Spec says the domain must define the basis first, so this needs an owner decision | MISSING | Med | S-05:105,132-135,202; S-16 table; W W4, WC-02 | Comments state the omission: Widgets/BudgetWidget.swift:8,159; Planning/NativeBudgetBar.swift:12; NativeBudgetPaceChart.swift:9; NativeBudgetPacePlot.swift:12; Application/Planning/NativeBudgetPace.swift:25 |
| 8 | iPad dashboard columns: blocks flow in two columns at a 380 pt minimum (456 at xxL), tiles in one strip of 180 pt minimum | PARTIAL (tiles adapt at 220 pt; blocks stay one column) | Med | H1437-1439, H3205; S-11:37-44 | Overview/NativeOverviewScreen.swift:41, 169-175; no column layout in blockView. Planning, Capital, Analytics roots are single lists |
| 9 | Budget large widget: envelopes with status | PARTIAL (shows Spent and Limit instead) | Med | S-16 table "Large adds the envelopes"; W WC-02 | Widgets/BudgetWidget.swift:105-110 and `figures`; SystemSurfaceBudget (SystemSurfaceSnapshot.swift:155) has no envelopes; rg -i envelope in Widgets: 0. Core data exists (NativeBudgetEnvelopeSection) |
| 10 | Widget configuration: choose space, period, budget, account set, trip. Only current-space defaults exist | PARTIAL | Med | S-16 Configuration, table "selected accounts"; W F1 "configured space" | All widgets use StaticConfiguration; rg AppIntentConfiguration, WidgetConfigurationIntent: 0; the snapshot holds one mounted space (SystemSurfaceHost.swift:101-113) |
| 11 | Palette on system surfaces: cover tile, tint, chart ink follow the chosen palette | PARTIAL (always Slate) | Med | W table line ~114 "palette deep color"; W Color system rebuild; S-16 | Widgets/Shared/SystemSurfaceFigure.swift:66-80 fixed ShellTint, ShellCoverDeep, ShellChartInk; ShellTint.swift:10-16 shows these are Slate; rg palette in Application/SystemSurfaces and App/SystemSurfaces: 0 |
| 12 | Restrained stickers: default on sentence chip and trip cover, flat stays available | MISSING | Med | S-09:286-294 (owner decision 2026-10-08); CUC 3183-3188; H498; widgets.html:670 | rg -i sticker, keyline in Swift: 0; SummaryChip flat capsule; OverviewContent/NativeOverviewContextCover.swift flat; Widgets/TripWidget.swift:19-31 flat |
| 13 | Month grid day tile: tile neutral fill, category mix, 30 pt disc with glyph, planned ring, dimmed past day; matched transition from strip | PARTIAL (number and spent amount cell) | Med | H555-556, H559 | Calendar/NativeCalendarGrid.swift:39-85; rg matchedGeometryEffect: 0 |
| 14 | iPad readable column: pushed page 720, Ask AI 640, record form 600, lead sentence 720 | MISSING | Med | H3206-3207; S-11 Readable width | rg maxWidth 720, 640, 600, 560, readableContentGuide: 0. Default List margins not checked |
| 15 | iPad sheet kinds: popover for small sheets, form and large form sizes | MISSING | Med | H1441; S-11 Sheets | rg `.popover(`, presentationSizing: 0. Add medium sheet and Settings cover follow later owner decisions (H 2026-10-22, 2026-10-29) and are not gaps |
| 16 | Transactions day header with day-total 3 pt track | MISSING | Med | H480 | TransactionsRoot.swift:157 flat ForEach; rg dayTotal, largestDay: 0. See overview-records lane |
| 17 | Budget warning notification | MISSING | Med | CUC 2654; docs/features/planning/f-035 | UNMutableNotificationContent only in UpcomingDue, PurchaseReminder, DailyLogging centers (Integrations/Notifications) |
| 18 | Context card on Planning below Upcoming | MISSING | Med | H492-498 | Overview only: NativeOverviewScreen.swift:187; rg Trip in PlanningRoot: 0 |
| 19 | Siri "When is rent due?" answer with date chip | MISSING | Low | CUC 2634, UC_SYSTEM_NOTES sentence forms | App/SystemSurfaces/Intents/SubscriptionCountIntent.swift:34-61 has three shortcuts: budget, category, count |
| 20 | In-app notification inbox rows with chips | MISSING | Low | CUC 2657, UC_SYSTEM_HANDOFF | rg Inbox: only SystemSurfaceLinkInbox and Wallet inbox |
| 21 | Shared-space event notification. May need a remote path; no local boundary exists | MISSING | Low | CUC 2655 | rg in notification centers: none |
| 22 | Card to trip zoom transition (mockup item is a proposal; no DESIGN rule) | MISSING | Low | H499 | rg matchedTransitionSource, navigationTransition: 0 |
| 23 | Trip cover during the trip: day count hero. Native says "View trip or event" | PARTIAL | Low | H496-498, W W5 | NativeOverviewContextCover.swift:29-33; no Day N of M in NativeOverviewTripDetail. Widget and Live Activity do have it |
| 24 | Main budget 14 pt lead bar, and ink bleed on that bar only. Native plays on each 8 pt budget row, also on Overview | PARTIAL | Low | ME 480-481; S-05:203; S-10:40 | NativeBudgetBar.swift:21,71-74; NativeOverviewBudgetRows.swift:35; PlanningRoot.swift:112 |
| 25 | Scan sweep on bank file runs (owner: receipt, photo, bank file) | PARTIAL (capture only) | Low | ME 480; H3414+ | scanSweep only at Capture/NativeCaptureFlow.swift:358 (source == .document) and NativeCaptureImageInput.swift:38; rg in Import: 0 |
| 26 | Haptics: selection on chart scrub | MISSING | Low | H ~596 Over time scrub | rg sensoryFeedback, UISelectionFeedback, haptic: 0 in Sources and App |
| 27 | Digit roll on headlines other than the Difference card; eye symbol replace transition | PARTIAL | Low | H ~594, ~598; S-10 Amount update | contentTransition only in SummaryCard/DifferenceCard+Parts.swift; MoreMenu.swift:18, ContextItem.swift:18 plain |
| 28 | Category strip label on the leading segment | PARTIAL | Low | H478 | NativeOverviewCategories.swift:88-105 has no overlay |
| 29 | Hidden Flow: neutral capsule tracks. Mockup is a proposal | PARTIAL (one flat block) | Low | H ~547 | NativeOverviewFlowChart.swift:28-30 |
| 30 | Sidebar space button opens the menu; Settings at sidebar bottom | PARTIAL (static header; both stay reachable through the toolbar avatar). System placement was accepted 2026-10-18 | Low | H1427-1433 | AppShell.swift:105-110; Chrome/SpaceMenu.swift:21; rg tabViewSidebarBottomBar: 0 |
| 31 | Widget opens its period: Overview link has no period and does not reset overviewMonth | PARTIAL | Low | S-16 Action; f-084 acceptance | SystemSurfaceLink.swift:5; SystemSurfaceLinkRouting.swift `.root` sets selection only; ShellState.swift:30 |
| 32 | Upcoming widget opens Planning, Upcoming; native opens the Overview route because Planning has no agenda | PARTIAL | Low | S-16 table | SystemSurfaceLinkRouting.swift `.upcoming` |
| 33 | Live Activity track drops at larger text | PARTIAL | Low | W system surface table; CUC la-ax3 | Widgets/TripLiveActivity.swift:108 unconditional |
| 34 | Hide updates the snapshot before the screen changes. Publication runs after the state change in a Task. Order only; the gap is short | PARTIAL | Low | S-12 Design default | SystemSurfaceHost.swift:79,143-150 |
| 35 | Overview Upcoming runway of 14 tiles (proposal; not in DESIGN) | MISSING | Low | H ~560 | rg runway: 0 |
| 36 | Request status row with 4 pt track | MISSING or not applicable; no such domain found | Low | H ~125; UC_ELEMENTS_HANDOFF | rg Request status, moneyRequest: 0 relevant |

### Fully implemented

- Widget bundle registers six widgets, Add control, Live Activity (Widgets/VeyrandiWidgetBundle.swift).
- All families in S-16, including Accounts small, medium, large with up to six rows and rates date.
- Snapshot built from real ledger read by SystemSurfaceSnapshotBuilder, wired at NativeAppView.swift:120; writes to app group; reloads timelines.
- Privacy projection: generic, permitted, hidden, locked; Settings picker persisted; StandBy audience.
- Stale caption, midnight timeline entries, placeholder, empty, locked, unavailable states.
- Deep links from widgets and notifications to record, trip, account, budget, subscription.
- Add entry control via OpenURLIntent.
- Trip Live Activity: start, update, end from host; banner and all island regions; generic and hidden projection.
- Due reminders: real UNCalendarNotificationTrigger, generic, permitted, hidden bodies, tap routing, Settings toggles.
- Siri: budget left, category spending with chip, subscription count; authentication required; hidden handling.
- Frost reveal on show and app-lock lift; scan sweep; scrub lens on Over time and net worth; ink bleed after a save; Reduce Motion.
- Motion tokens; Over time stagger; chart mode fade; Customize Move up and Move down.
- Track language: envelope bars, capital balance bar with estimate stripes, share-of-assets tracks, subscription share rows.
- Flow bands with Shortfall and list equivalent.
- Context cover on Overview and trip detail, with Settle up section.
- Four palettes in Settings with persistence, in-app assets and Increase Contrast sets.
- Hidden mode: in-memory by owner decision, opaque inactive cover, search caption, tracks stay.
- iPad: sidebarAdaptable TabView, account balance column at 1100 pt.

### Not verified

- Nothing rendered: WidgetKit layouts, tinted and clear looks, StandBy, Dynamic Island, VoiceOver, shader output, iPad sidebar.
- justSaved timing against the Planning tab when a save starts elsewhere.
- Default iPad List margins and system hover on rows.
- Line references marked ~ are approximate table rows.
- Mockup items marked proposal are listed as gaps with that note; the owner decides if they are in scope.
