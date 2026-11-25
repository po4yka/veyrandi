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
- Each question, also a retry, is a new run. The device route runs it, and a cloud route reviews it first. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A failed question returns to an empty composer for correction. Unsent text in the composer has priority. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- The request uses the reporting currency and the rates of Settings for accounts in several currencies. The reviewed request keeps these rates. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)
- A retry reads the current records and has its own review. (`Sources/VeyrandiUI/Destinations/AskAIPage.swift`)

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

### VeyrandiUI: Transactions list

- An open record keeps the system selection highlight, which a custom row background removes. A Viewer has no row action that changes the book. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Transactions search

- Search hides the root toolbar and its More menu. The Filters button therefore stays in the list while Search is on. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)

### VeyrandiUI: Transactions selection

- The month and Search also change the listed records. A selection is cleared so that it never names a record that is off the list. (`Sources/VeyrandiUI/Destinations/TransactionsRoot.swift`)
