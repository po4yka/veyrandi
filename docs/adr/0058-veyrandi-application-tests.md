# 0058. Decisions in VeyrandiApplicationTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### AI charges

- OpenRouter reports a changed route in a complete answer with usage, so the request is paid. The meter releases the held estimate only for a failure that cannot have a charge. (`Tests/VeyrandiApplicationTests/AI/NativeAIFailureChargeTests.swift`)
- A server error has an unknown charge. A second send under one held estimate could be a second charge. (`Tests/VeyrandiApplicationTests/AI/NativeAIFailureChargeTests.swift`)
- Without a connection nothing was sent, so the meter releases the held estimate. A connection that failed on the way may have delivered the request. (`Tests/VeyrandiApplicationTests/AI/NativeAIFailureChargeTests.swift`)
- A provider can charge a request that ends truncated, refused, or unanswered. Its estimate stays held. (`Tests/VeyrandiApplicationTests/AI/NativeAILimitTests.swift`)
- A route change found before the send, a refused limit, and no connection sent nothing, so these failures cannot have a charge. (`Tests/VeyrandiApplicationTests/AI/NativeAnalysisFailureActionTests.swift`)

### AI cost estimate

- NativeAICostEstimate.maximum bounds input tokens by UTF-8 bytes, not by characters. The text "кофе" has 4 characters and 8 bytes. (`Tests/VeyrandiApplicationTests/AI/NativeAICostTests.swift`)

### AI pricing

- Prices from the model list take precedence over the built-in price table when both exist. (`Tests/VeyrandiApplicationTests/AI/NativeAIUsageMeterBehaviorTests.swift`)
- OpenRouter has no price table in the app. Its prices come from the model list only. (`Tests/VeyrandiApplicationTests/Analysis/NativeAnalysisCloudRouteTests.swift`)

### Access

- The purchase date is App Store time. A device clock a few seconds behind it still has the purchase. (`Tests/VeyrandiApplicationTests/Access/NativeAccessEvaluationTests.swift`)

### Ask AI data scope

- A budget with a record in another currency is incomplete without a reviewed rate. It stays out of the data that Ask AI sends. (`Tests/VeyrandiApplicationTests/Analysis/NativeConversationDomainTests.swift`)

### Ask AI validation

- A reply with an amount that the app did not calculate is refused after it arrived. (`Tests/VeyrandiApplicationTests/Analysis/NativeConversationTests.swift`)
- Records that change while the model answers make the reply stale. (`Tests/VeyrandiApplicationTests/Analysis/NativeConversationTests.swift`)

### Automation

- The request file cannot be read on a locked device. A new request must not replace the requests that wait in it. (`Tests/VeyrandiApplicationTests/Automation/NativeAutomationRequestStoreUnreadableTests.swift`)

### Balance history

- The opening balance belongs to the start of its day, before any movement of that day. (`Tests/VeyrandiApplicationTests/NativeBalanceHistoryTests.swift`)

### Bank import

- The XLSX reader streams the sheet and meets the row limit before a broken end of the deflated data. A reader that inflates the whole entry first would fail. (`Tests/VeyrandiApplicationTests/Import/NativeImportReadingRulesTests.swift`)
- The records and the repeating plans of an import are one command, so a failed save leaves neither. (`Tests/VeyrandiApplicationTests/Import/NativeImportRepeatTests.swift`)
- The XLSX reader ignores the CRC field, so the sample zip keeps it zero. (`Tests/VeyrandiApplicationTests/Import/NativeWorkbookSamples.swift`)
- BIFF5 files name the stream "Book". The reader reads only a BIFF8 "Workbook" stream. (`Tests/VeyrandiApplicationTests/Import/NativeXLSRecordTests.swift`)

### Budget bar

- Each part of the bar takes half of the 2 pt gap. A part shorter than the 8 pt cap of the round ends stays hidden. (`Tests/VeyrandiApplicationTests/NativeBudgetBarSegmentsTests.swift`)

### Budget pace

- The period stepper stops at the data bounds. Previous stops at the period with the earliest record. Next stops at the current period or the latest period with a future-dated record. (`Tests/VeyrandiApplicationTests/NativeBudgetPaceBoundsTests.swift`)
- The section reads the budget and the period from the financial read of its basis. The book can be ahead of the read right after an edit, and the engine refuses a plan that the read does not hold. (`Tests/VeyrandiApplicationTests/NativeBudgetPaceBoundsTests.swift`)

### Budget rates

- Without a rate every figure of the budget is unavailable. It never shows a partial amount. (`Tests/VeyrandiApplicationTests/Planning/NativeBudgetRateAgreementTests.swift`)

### CSV export

- The share sheet writes the text as a CSV file, so it starts with the byte order mark that Excel needs. (`Tests/VeyrandiApplicationTests/NativeRecordListingTests.swift`)

### Cash budget

- Owner decision 1: after the record is removed, the use stays, counts for nothing, and is named as a gap. (`Tests/VeyrandiApplicationTests/NativeCashBudgetUseTests.swift`)

### Category chips

- The category chips are ordered by the count of records of the last 90 days, then by name. (`Tests/VeyrandiApplicationTests/NativeEntryCategoryChipTests.swift`)

### Debt interest

- Each payment posts its interest in whole cents. (`Tests/VeyrandiApplicationTests/NativeDebtPayoffTests.swift`)

### Deposit settlement

- A new amount of a settlement is a correction of that record. Its tags, report exclusion, and note stay. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementEditTests.swift`)
- A restored return keeps its cash only when the deposit limit allows it. Otherwise the restore is refused. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)

### Exchange rates

- A locked credential store must reach the caller as itself, never as a rejected key or a transport fault. (`Tests/VeyrandiApplicationTests/Exchange/FXCredentialFailureTests.swift`)
- Sources that stamp the UTC day can return a table dated after the local day of a caller who is behind UTC. A latest read must handle this. (`Tests/VeyrandiApplicationTests/Exchange/FXLatestCutoffTests.swift`)
- A conversion needs both legs on one date. A pair can be unusable while no currency is stale, because stale judges each currency by its newest row. (`Tests/VeyrandiApplicationTests/Exchange/FXReadConversionTests.swift`)
- A rate dated after today is not known yet. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseReviewMinimumTests.swift`)

### Foreign currency

- A refund of a foreign purchase moves the amount that the bank credited. The purchase rate would value it differently. (`Tests/VeyrandiApplicationTests/NativeEntryForeignCurrencyTests.swift`)

### Income position

- The fixture holds the Eurostat ilc_di01 cut-offs of Germany for 2025 as the API returned them on 2026-11-11. (`Tests/VeyrandiApplicationTests/Statistics/NativeIncomePositionTests.swift`)
- An income in another currency is never compared without a rate. (`Tests/VeyrandiApplicationTests/Statistics/NativeIncomePositionTests.swift`)

### Money rounding

- Exact shares of the returns are summed and quantized once. Two returns give 60.99 EUR, not the sum of two rounded parts. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- Quantizing each return one by one can overpay the last return by EUR 0.01. The deposit closes on the exact total. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- Quantizing each return one by one can give back EUR 14.99 for a deposit of EUR 15. The deposit closes on the exact total. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- An accepted EUR to USD rate of 2 gives the exact multiplier 1/2. A rate of 3 has no finite decimal inverse. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- A return that changes its amount takes up the rounding of the other returns. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- Stored cash depends on the order of the returns. A restored return takes up the difference from the exact total. (`Tests/VeyrandiApplicationTests/NativeDepositSettlementTests.swift`)
- A EUR 12.34 expense at 2.75 GEL per EUR moves GEL 33.94, because 33.935 rounds half to even. (`Tests/VeyrandiApplicationTests/NativeEntryForeignCurrencyTests.swift`)
- A rate with twelve digits cannot give back a large credited amount, so the stored rate keeps more digits. (`Tests/VeyrandiApplicationTests/NativeRecordLinkTests.swift`)
- Percent shares round half to even. 2.5 percent gives 2 and 3.5 percent gives 4. (`Tests/VeyrandiApplicationTests/NativeSubscriptionMonthShareTests.swift`)
- The plan projection keeps the exact ratio of the average month. Only the display rounds it. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanTests.swift`)
- A split of an amount gives the extra minor unit to the first shares, for example 33.34 + 33.33 + 33.33. The shares always add up to the total. (`Tests/VeyrandiApplicationTests/Overview/NativeTripBalanceTests.swift`)
- A percent change is calculated exactly and quantized once to a compact whole percent. (`Tests/VeyrandiApplicationTests/OverviewFigureSemanticsTests.swift`)
- A plan sums its lines exactly and rounds once. Rounding each line first would give a different total. (`Tests/VeyrandiApplicationTests/Plans/NativePlanAnalysisTests.swift`)
- A price converts to the budget currency without rounding before work hours are calculated. A price rounded first would change the result. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- The daily allowance divides the exact amount and rounds once. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseSnippetTests.swift`)

### Overview capital

- The debt engine refuses a horizon of more than 36600 days. That debt becomes a row without a value and does not fail the read. (`Tests/VeyrandiApplicationTests/Overview/OverviewCapitalDebtGapTests.swift`)

### Places report

- The report sorts the largest total first and tells places apart by identity. A place keeps its address. (`Tests/VeyrandiApplicationTests/Places/NativePlacesReportTests.swift`)
- Places with equal days sort by identity, not by amount. (`Tests/VeyrandiApplicationTests/Places/NativePlacesReportTests.swift`)
- A reference to a place that the catalog does not hold keeps its amount. It never drops out of the sum. (`Tests/VeyrandiApplicationTests/Places/NativePlacesReportTests.swift`)

### Plan payments

- A payment link and its stage share one currency. Paid and due amounts are never compared across currencies. (`Tests/VeyrandiApplicationTests/Plans/NativePlanStageCurrencyTests.swift`)
- A link to a removed record stays. It pays nothing and shows as a gap (owner decision). (`Tests/VeyrandiApplicationTests/Plans/NativePlanWorkflowTests.swift`)

### Purchase cap

- A planned total that equals the cap is not over the cap. (`Tests/VeyrandiApplicationTests/Purchases/NativeCapForecastTests.swift`)
- A cap counts only records up to today. A later record is accepted but not counted. (`Tests/VeyrandiApplicationTests/Purchases/NativeCapStatusTests.swift`)
- An archived record still counts in the cap. Archiving keeps the financial effect. (`Tests/VeyrandiApplicationTests/Purchases/NativeCapStatusTests.swift`)

### Purchase challenge

- A challenge counts spending in every currency. A sum that lacks a rate is unavailable and never reads as On track. (`Tests/VeyrandiApplicationTests/Purchases/NativeChallengeCurrencyTests.swift`)
- A tag on a record or on a part covers the whole part. A tag on a split covers that split. (`Tests/VeyrandiApplicationTests/Purchases/NativeChallengeTagTests.swift`)

### Purchase check

- The 90-day window of similar purchases starts at today minus 89 days. The day before it is outside. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseCheckGapTests.swift`)
- A refund larger than the expenses in the window floors the net total at 0.00. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseCheckGapTests.swift`)
- The actions are in a fixed order and none is a default. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseSnippetTests.swift`)

### Purchase follow-up

- A wait notice fires at 09:00 local time. A wait that ends after 09:00 gets its notice on the next day. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseFollowUpTests.swift`)
- A wait that ends before 09:00 gets its notice at 09:00 on the same day. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseFollowUpTests.swift`)

### Purchase goal delay

- The days to a goal deadline count today. A delay in days rounds up. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseGoalDelayTests.swift`)

### Purchase review

- The review minimum is in the reporting currency. The raw number of another currency does not decide. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseReviewMinimumTests.swift`)
- A refund saved on the record page names the purchase. The review needs no mark of its own. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseRuleExampleTests.swift`)

### Purchase wait

- A price edit after the start does not move the end of a wait. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseRuleExampleTests.swift`)
- Not this for one record: the pair is not offered again, and other candidates stay. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseRuleExampleTests.swift`)
- A wait counts calendar days, not 24-hour blocks. A clock change gives a wait of 169 hours. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseWaitDaysTests.swift`)
- A wait that ends in a clock gap ends at the first valid minute after the gap. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseWaitDaysTests.swift`)
- A clock gap at midnight also ends the wait at the first valid minute. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseWaitDaysTests.swift`)

### Purchase wait tier

- The wait tier compares the converted price, not the raw number of the price currency. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- The tier compares the exact converted price. 24.9964 is below 25.00 although it displays as 25.00. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- A wait rule in another currency needs a rate only when it can change the result. A price below the first tier can still need the rule. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- A paused wait rule asks for nothing, so it needs no rate. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- The order of the wait rules does not change the result. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)
- A rule with the days of the tier or fewer cannot change the wait, so it needs no rate. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseConversionTests.swift`)

### Record split

- Owner decision 2026-11-08: a split part can be a transfer to another account of the person. That part moves money and is not spending. Undo returns the record as it was. (`Tests/VeyrandiApplicationTests/NativeRecordSplitTests.swift`)
- A transfer part cannot leave the purchase below the refunds that link to it. (`Tests/VeyrandiApplicationTests/NativeRecordSplitTests.swift`)

### Refunds

- Owner decision 2026-11-08: a refund of a foreign purchase moves the amount that the bank credited. The rate difference stays on the purchase as a gain or loss. (`Tests/VeyrandiApplicationTests/NativeRecordLinkTests.swift`)
- Owner decision 2026-11-08: a refund of a split purchase has the same category shares as the purchase. (`Tests/VeyrandiApplicationTests/NativeRecordLinkTests.swift`)

### Shopping checkout

- The date was reviewed on its day. A device day that moved back does not refuse the pending checkout. (`Tests/VeyrandiApplicationTests/Life/NativeLifeToolsTests.swift`)
- A refund in the window counts against its spending, as in budgets. (`Tests/VeyrandiApplicationTests/Life/NativeLifeToolsTests.swift`)

### Similar purchases

- A parent category counts its subcategories. A child category does not count the parent's own records. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseSimilarTests.swift`)
- A payee match also counts an uncategorized record of that payee. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseSimilarTests.swift`)

### Story report

- Each week names its own records, so its source page does not depend on another report. (`Tests/VeyrandiApplicationTests/Story/NativeStoryTests.swift`)

### Subscription plan

- Only the price terms that cover a day of the window decide the plan currency. A past term in another currency does not count. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanScopeTests.swift`)
- A window with prices in two currencies for one subscription has no sum in one currency. The plan keeps the row out of the plot. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanScopeTests.swift`)
- An inactive rule or inactive recurrence terms make a gap on each date. The plan never shows a zero and is incomplete, as in the engine. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanScopeTests.swift`)
- The whole percents of the plan rows add up to 100. The floors are taken first, and the largest remainder takes each missing percent. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanTests.swift`)
- A price term ends on its last day, and the next term starts the day after. A charge on the end day takes the old price. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanTests.swift`)
- Percent shares add up to 100 by the largest remainder, and a free subscription has a share of zero. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPlanTests.swift`)
- A price line whose terms ended has no planned run. A dashed run would show a price that no longer applies. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPriceStepsTests.swift`)
- A day that no term covers breaks the price line into two runs. That day has no step. (`Tests/VeyrandiApplicationTests/NativeSubscriptionPriceStepsTests.swift`)

### System surfaces

- The app lock has priority over hidden mode. (`Tests/VeyrandiApplicationTests/SystemSurfaces/SystemSurfaceDisplayTests.swift`)
- The snapshot file stores whole seconds, so a date round trip drops fractions. (`Tests/VeyrandiApplicationTests/SystemSurfaces/SystemSurfaceLinkTests.swift`)
- A due reminder whose lead day is in the past fires today. (`Tests/VeyrandiApplicationTests/SystemSurfaces/SystemSurfaceProjectionTests.swift`)

### System surfaces privacy

- The host removes the snapshot and reloads the widget timelines when hidden mode comes on or the app lock is on. (`Tests/VeyrandiApplicationTests/SystemSurfaces/SystemSurfaceDisplayTests.swift`)

### Tags

- A tag archived after use does not block the record that has it. No other record can take it. (`Tests/VeyrandiApplicationTests/NativeRecordEditTests.swift`)

### Test timing

- A missing event fails after 30 seconds. A wait ends as soon as its event arrives, so only a defect pays this cost, and a loaded machine does not fail a test. (`Tests/VeyrandiApplicationTests/Exchange/FXCoalescingTests.swift`)
- The poll pause sleeps and does not spin. A sleep frees the worker thread for the task that the poll waits for. (`Tests/VeyrandiApplicationTests/Exchange/FXCoalescingTests.swift`)

### Trip balance

- A retained deposit moves no cash because the deposit was paid before. (`Tests/VeyrandiApplicationTests/Overview/NativeTripBalanceTests.swift`)
- A record cannot hold more decimals than its currency. Each split must be in whole minor units. (`Tests/VeyrandiApplicationTests/Overview/NativeTripBalanceTests.swift`)

### UI test fixtures

- The cancellation of this test runs in a child task, because a cancelled test task counts as a skipped test on the Simulator. (`Tests/VeyrandiApplicationTests/Analysis/NativeConversationTests.swift`)

### Wallet confirmation

- A confirmation is idempotent. If the mark of a payment is lost, the ledger names the expense and a second confirmation adds none. (`Tests/VeyrandiApplicationTests/Purchases/NativePurchaseDecisionTests.swift`)

### Wallet inbox

- The same payment within 30 seconds is a repeated trigger. The merchant compares without letter case. (`Tests/VeyrandiApplicationTests/Purchases/NativeWalletInboxFileTests.swift`)
- An untagged entry belongs to the open book. A tagged entry waits for its own book. (`Tests/VeyrandiApplicationTests/Purchases/NativeWalletInboxFileTests.swift`)
- A package test cannot lock a device. Entry files without read permission stand for a locked device: an append must succeed and must read none of them. (`Tests/VeyrandiApplicationTests/Purchases/NativeWalletInboxFileTests.swift`)
- The protection class test writes a probe file first. A file system that does not keep the class, as on a GitHub-hosted runner, proves nothing, so the test ends there. A physical device must keep the class. (`Tests/VeyrandiApplicationTests/Purchases/NativeWalletInboxFileTests.swift`)

### Wallet reply

- A payment over the budget leaves an allowance of zero. The allowance is never negative. (`Tests/VeyrandiApplicationTests/Purchases/NativeWalletReplyTests.swift`)
