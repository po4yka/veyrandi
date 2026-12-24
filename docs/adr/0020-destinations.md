# 0020. Decisions in Destinations

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Ask AI

- A reply shows only after the app checks it. It changes no record until the person taps Apply. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- The question of the run in progress is stored apart from the composer. "Ask again" or "Try again" then does not replace a text that the person typed and did not send. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A question leaves the composer only when the run starts. A failure before the run is saved returns it. A text that is not the sent question stays in the composer. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A periodic review from Settings starts its own thread over its period. If the completed run of that period exists, it opens instead, so one period never sends twice. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A busy page drops the pending review, as it drops a question, so the review is never sent later without a tap. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A busy page drops the pending question, so the question is never sent later without a tap. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- Each question, also a retry, is a new run. The page shows the review first when needsReview asks for it, or when the scope of a source card needs a new review. Otherwise the question runs at once. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A failed question returns to an empty composer for correction. Unsent text in the composer has priority. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- The request uses the reporting currency and the rates of Settings for accounts in several currencies. The reviewed request keeps these rates. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A retry reads the current records. The same rule as for a new question decides about its review. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)

- An example question is written and sent in the model language, not in the interface language. A question in an unsupported language makes the model refuse the request, also after the person selects English. (`Sources/VeyrandiUI/Destinations/AskAIQuestionCard.swift`)
- The example questions stay visible when the model cannot answer. An empty page does not show what Ask AI can do, and it hid them for each person whose language the on-device model does not support. (`Sources/VeyrandiUI/Destinations/AskAIPage+Opening.swift`)
- One orb stays on the page through the sleeping, awake and thinking states. A slot marks its place, so the orb moves and is not replaced. (`Sources/VeyrandiUI/Destinations/AskAIOrb.swift`)
- The arrival plays for the first text of a run: the first streamed sentence, or the checked answer when nothing streamed. A second effect for the checked answer would hide the text that the person already reads. (`Sources/VeyrandiUI/Destinations/AskAIPage+Opening.swift`)
- A run that Trash restores into the open thread does not take the place of the running question. The page keeps its orb and its Cancel action until the run ends. (`Sources/VeyrandiUI/Destinations/AskAIPage+Opening.swift`)

### VeyrandiUI: Ask AI privacy

- Hidden mode shows no text of a streamed answer in AskAIProvisionalAnswer. The model prose can name an account. Each amount stays a placeholder until the check. (`Sources/VeyrandiUI/Destinations/AskAIPageParts.swift`)

### VeyrandiUI: Budget

- A cash budget shows its name only. Its remaining amount is the outstanding funded cash, not the limit less the spending. (`Sources/VeyrandiUI/Destinations/PlanningRoot.swift`)

### VeyrandiUI: Debt payments

- nextPayment hides the amount in hidden mode. It shows the payment count only when the minimum payments clear the debt. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)

### VeyrandiUI: Financial day

- An app that stays open past midnight must not keep the figures of the old day. CapitalRoot sets now again when the scene becomes active. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)

### VeyrandiUI: Goals

- A goal that is not active stays in the goals list, because this list is the only way to open it. It shows apart from the active goals. (`Sources/VeyrandiUI/Destinations/PlanningRoot.swift`)

### VeyrandiUI: Hidden amounts

- Export takes the shown records, so the Export item leaves the Transactions menu while amounts are hidden. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)
- The light of the Capital root takes its mood from the sign of the net worth: surplus for zero or more, deficit for a negative value. With hidden amounts, and with no net worth, the mood is neutral, because the color of the light would show the sign of a hidden amount. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)

### VeyrandiUI: Investment valuation

- A price counts from the instant of its observation. A new record therefore needs a new valuation instant, so CapitalRoot sets now again. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)

### VeyrandiUI: Overview figures

- CapitalRoot reads the month of today with the same query as Overview. Both pages then state the same figures. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)

### VeyrandiUI: Split view layout

- The list column of a split view has a compact width class. Code cannot read the detail pane from size classes, so the panes pass besideRecordPane. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Subscriptions

- The Planning block lists the active group only. The list page shows the rest. (`Sources/VeyrandiUI/Destinations/PlanningRoot.swift`)

### VeyrandiUI: SwiftUI environment order

- The Capital menu environment value is set after rootChrome. The toolbar More menu then reads the Capital items. (`Sources/VeyrandiUI/Destinations/CapitalRoot.swift`)
- The Planning menu environment value is set after rootChrome. The toolbar More menu then reads the Planning items. (`Sources/VeyrandiUI/Destinations/PlanningRoot.swift`)
- The Transactions menu environment value is set after rootChrome. The toolbar More menu then reads the Transactions items. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Transactions day line

- The load key of the day line has the query with no day filter. A tap on a day changes only the day filter, so the line does not load again and keeps each day of the period while the list shows one day. (`Sources/VeyrandiUI/Destinations/TransactionsRoot+DayLine.swift`)
- While a new line loads, the root shows the stored line when its query, its period, and its space agree with the new key. A change of the generation, the rates, or the Hide amounts value therefore does not remove the row while the new line loads, and the list below does not jump. (`Sources/VeyrandiUI/Destinations/TransactionsRoot+DayLine.swift`)
- The first weekday of a week slot comes from the calendar of the locale, as a weekday number that starts at Monday. The data type has no access to the environment. (`Sources/VeyrandiUI/Destinations/TransactionsRoot+DayLine.swift`)
- The empty month draws its own empty day line from the period and today, and does not wait for the load of the day line. The line therefore stays in place when a person goes through months without records. (`Sources/VeyrandiUI/Destinations/NativeEmptyMonth.swift`)
- The import sheet of the empty month stays on the Transactions root. The first imported record removes the empty month, and a sheet on that row would close with it. (`Sources/VeyrandiUI/Destinations/TransactionsRoot+DayLine.swift`)
- The motion of a first mark starts only from a save that adds one record to an empty result of the same query. An import, a sync, and a first view give the final state at once, because the person did not make that one mark there. (`Sources/VeyrandiUI/Destinations/NativeEmptyMonthState.swift`)
- The motion of a first mark waits until no sheet covers the day line. The results change while the entry sheet is still open, and the motion would end behind it. (`Sources/VeyrandiUI/Destinations/NativeFirstMarkMotion.swift`)
- The motion of a first mark does not change the height of the row. A list applies a new row height at once, so an animated height made the line jump. The threads go below the row for this time only. (`Sources/VeyrandiUI/Destinations/NativeFirstMarkMotion.swift`)
- The first result after an empty month replaces it with no animation. The message and the actions are in the row of the day line, so a fade showed two full layouts on top of each other. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)
- A first mark is a record with the initial revision. An undo of a move to Trash and an edit of the date also use the save origin of the ledger session, so the origin alone made a restored record play the motion. (`Sources/VeyrandiUI/Destinations/NativeEmptyMonthState.swift`)
- The row is one accessibility element with the adjustable trait. A step moves to the next slot with records and sets the filter with no toggle; only a tap toggles, so a step back to the selected day does not remove the filter. (`Sources/VeyrandiUI/Destinations/NativeTransactionDayLineRow.swift`)
- A tap on a week slot sets the date range of the query, because the query has no filter for a week. The period of the line then is that week, and the line shows its days. The range that the person set before is not kept. The owner did not confirm this rule. (`Sources/VeyrandiUI/Destinations/NativeTransactionDayLineRow.swift`)
- With hidden amounts or with the time unit the row gives no amount to the mark and speaks no amount. The lengths stay in money with the time unit, because a length is a share of the largest slot. The owner did not confirm the rule for the time unit. (`Sources/VeyrandiUI/Destinations/NativeTransactionDayLineRow.swift`)

### VeyrandiUI: Transactions list

- An open record keeps the system selection highlight, which a custom row background removes. A Viewer has no row action that changes the book. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Transactions search

- Search hides the root toolbar and its More menu. The Filters button therefore stays in the list while Search is on. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Transactions selection

- The month and Search also change the listed records. A selection is cleared so that it never names a record that is off the list. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)
