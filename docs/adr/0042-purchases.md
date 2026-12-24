# 0042. Decisions in Purchases

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Calendar

- NativePurchaseDays.weekdayIndex counts from 1 January 2001, which was a Monday. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)

### VeyrandiApplication: Money rounding

- NativePayInParts.split gives equal parts in whole minor units and puts the remainder in the last part, so 100.00 in 3 is 33.33, 33.33, 33.34. (`Sources/VeyrandiApplication/Planning/NativePayInParts.swift`)
- NativeSavingTime.months rounds half to even to one place. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- The allowance divides the exact remainder, and only the shown value rounds, so there is one rounding. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- hours keeps the price exact in the pay currency until the quotient rounds, so there is one rounding. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativeRatesToday.rounded rounds half to even to the minor units of the target, as other converted money. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)
- A largest remainder total can move one unit away from a part. That refund then splits on its own. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)

### VeyrandiApplication: Purchase book

- NativePurchaseBook moves no money. The ledger stays the only source of actuals. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)

### VeyrandiApplication: Purchase check

- A line of the check with no value names its reason. A missing value is never shown as zero. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativeAllowanceAfter shows 0.00 a day for a purchase over the capacity. The deficit goes in shortBy. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativeSavingTime is the price over the average monthly saving of the last three whole months. Saving is income less net spending. It is an estimate and moves no money. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativeNetTotal is expenses less refunds floored at zero. It is never a partial sum. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativeSimilarPurchases counts expense records of the category, its subcategories, or the payee in the last 90 financial days. A record that matches both counts once. Refunds reduce the total but not the count, and a total below zero shows zero. Without a rate only the total is missing. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativePurchaseCheck is never stored. Only Buy now, Wait, or Skip writes a record. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativePurchaseCheck.missingRate returns the first lacking rate in the order of the sheet. When that rate is saved, the check names the next one. includingTotal is false when hidden amounts hide the similar total. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- Payee names are not unique, so a name can match more than one payee. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- With no reporting currency set, the similar purchases total and the wait tier use the price currency. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- NativePurchaseCheck.savingTime uses the three whole calendar months before today at the rates of today. Transfers are not counted. Fees, retained deposits, and paid interest are spending, and earned interest is income, as in the reports. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- goalDelay uses the goal with the nearest date, then by name. The delay is the price over the saving rate a day, rounded up to whole days. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- A budget that is incomplete only because of missing rates stops the search and names the rates. The line must not say that no budget covers the category and must not use another budget in silence. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- A plan holds a limit only in the budget currency. A period with a limit and an unknown capacity has an unknown carry, so missingRates walks to the period before it, whose rollover is the cause. The walk ends at a known capacity. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheck.swift`)
- After a failed read of the currency settings the reporting currency is unknown, so the total has no currency. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)
- NativeRatesToday.isAvailable is false after a failed read of the currency settings. Rates and the reporting currency are then unknown, not absent. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)
- NativeRatesToday.forPurchase uses the price currency only for loaded settings with no reporting currency. After a failed read a caller checks isAvailable first. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)
- NativeNetSpending converts each currency at the rate of today. A currency without a rate makes the total a missing rate. The total is never a partial sum. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)
- NativeNetSpending.total rounds the net sum once. Only the final sum floors at zero, so a later expense still nets against a refund in the same period. (`Sources/VeyrandiApplication/Purchases/NativePurchaseCheckSupport.swift`)

### VeyrandiApplication: Purchase patterns

- Time bands are 06-12, 12-18, 18-22, and 22-06. Income bands are 0-2, 3-7, and 8 or more days after the last income record. (`Sources/VeyrandiApplication/Purchases/NativePurchasePatterns.swift`)
- The percent of Not worth it rounds half up and shows only with five or more answers. (`Sources/VeyrandiApplication/Purchases/NativePurchasePatterns.swift`)
- Groups list only answered reviews of active records. A deleted record leaves every group. (`Sources/VeyrandiApplication/Purchases/NativePurchasePatterns.swift`)
- NativeSmallPurchases counts each record once, whatever its number of parts. (`Sources/VeyrandiApplication/Purchases/NativePurchasePatterns.swift`)

### VeyrandiApplication: Purchase pay in parts

- NativePayInParts fees and interest are totals. Nil means not entered yet, and zero is a valid value. The app never estimates them. (`Sources/VeyrandiApplication/Planning/NativePayInParts.swift`)
- NativePayInParts.preview splits each part into whole minor units. The last payment takes the remainder, so the principal parts add up to the price and the purchase cost counts once. (`Sources/VeyrandiApplication/Planning/NativePayInParts.swift`)
- NativePayInParts.month clamps to the last day of a month that lacks the day. (`Sources/VeyrandiApplication/Planning/NativePayInParts.swift`)

### VeyrandiApplication: Purchase plans

- The wait owns the decision and the plan shows it. One sync after each decision is enough, and a retry after a partial save changes nothing that already saved. (`Sources/VeyrandiApplication/Purchases/NativePurchasePlans.swift`)
- A completed plan stays completed. It can only be reopened. (`Sources/VeyrandiApplication/Purchases/NativePurchasePlans.swift`)
- A confirmed record links once. Its costs count as delivered, and the plan completes unless a stage still waits for a payment. (`Sources/VeyrandiApplication/Purchases/NativePurchasePlans.swift`)
- An installment plan has the price and the stated fees and interest as costs, so the price counts once. Each payment is an obligation, not another purchase. (`Sources/VeyrandiApplication/Purchases/NativePurchasePlans.swift`)

### VeyrandiApplication: Purchase refund

- A refund is its own record that returns money to the account of the expense. It keeps the payee and the category shares. The expense stays as it was. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- A quantized rate keeps 12 digits. The credited amount must come back from the rate exactly. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- Owner decision 2026-11-08: a refund of a foreign purchase needs the amount that the bank credited, in the account currency. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- Owner decision 2026-11-08: a refund takes the category shares of the purchase. The shares of the refunded total minus the shares of the earlier total keep the sum of all refunds in the purchase shares, so small refunds do not drift to one part. A share of zero is left out. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- returnedMoney moves the credited amount at the rate that the two amounts give. The rate must give back the credited amount exactly. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- Twelve digits suit ordinary amounts. A large amount needs more digits before the credited amount returns. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)
- A category of the purchase stays usable after it is archived. Another category must be active. (`Sources/VeyrandiApplication/Ledger/NativePurchaseRefund.swift`)

### VeyrandiApplication: Purchase reminders

- The reminder text is generic, so a locked device shows no name or amount. (`Sources/VeyrandiApplication/Purchases/NativePurchaseReminders.swift`)
- notBefore is the end of a wait. The scheduler moves a fire time that its own time zone puts earlier to the next day. (`Sources/VeyrandiApplication/Purchases/NativePurchaseReminders.swift`)
- A review reminder fires on its review day, a return reminder two days before the window closes, and a wait reminder on the first day at the fire hour that is not before its end. A past reminder day is not planned. (`Sources/VeyrandiApplication/Purchases/NativePurchaseReminders.swift`)

### VeyrandiApplication: Purchase restore

- A restored book moves each reference to its restored identity. A reference that the restore did not keep is dropped, so it never attaches to an unrelated record. (`Sources/VeyrandiApplication/Purchases/NativePurchaseRestore.swift`)
- A pending change whose category was not restored is dropped, so it never turns into a delete. (`Sources/VeyrandiApplication/Purchases/NativePurchaseRestore.swift`)

### VeyrandiApplication: Purchase review

- An edit keeps the review answer and the return window. A refund marks them refunded. A deleted record drops out of every rate. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)
- The minimum is an amount of the reporting currency. Another currency compares at the rate of today, rounded as other converted money. With no rate the expense qualifies, so a review is never skipped silently. (`Sources/VeyrandiApplication/Purchases/NativePurchaseReviews.swift`)
- reminderPassed is true when the day is before today or it is today at or after the fire hour. The window stays listed and no late notification is sent. (`Sources/VeyrandiApplication/Purchases/NativePurchaseReviews.swift`)

### VeyrandiApplication: Purchase settings

- NativePurchaseSettings.payJob wins over payPerHour as the pay basis. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)

### VeyrandiApplication: Purchase snippet

- The snippet is a read-only preview of a check. Making it writes nothing, so showing it again writes nothing. (`Sources/VeyrandiApplication/Purchases/NativePurchaseSnippet.swift`)
- A system action passes the price as text. The snippet accepts only a positive amount in a known currency. Otherwise it asks for the price or says that the amount is not available, and it never assumes one. (`Sources/VeyrandiApplication/Purchases/NativePurchaseSnippet.swift`)

### VeyrandiApplication: Purchase wait

- The tier and the end of a wait are fixed at its start. A later price edit does not shorten the wait. Only an extension moves the end. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)
- A saved wait keeps its saved end. A new calculation can differ after a change of time zone data, and the end of a wait never moves by itself. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)
- NativePurchaseWait.daysLeft counts calendar days in the zone of the wait. A clock change inside the wait adds no day. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)
- NativePurchaseWait.reopen refuses when funding moved to a goal or a confirmed record exists. Those facts live in the ledger, and a reopened wait would hide them. (`Sources/VeyrandiApplication/Purchases/NativePurchaseBook.swift`)
- The standard tiers are: below 25 no wait, from 25 one day, from 100 seven days, from 500 thirty days. A space can edit its tiers. A commitment can require more days, and then the larger value applies. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- NativePurchaseWaits.end keeps the same local time in the zone of the wait across clock changes. When a clock change skips that local time on the end date, the wait ends at the first valid minute after it. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- The daylight saving search starts before the day, because a change at midnight is the start of the day itself. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- NativeWaitCandidate is only a candidate. Only a confirmation links the expense to the wait. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- A candidate is an expense on or after the start day, in the same currency, within 10 percent of the last price. It matches by category, payee, or a note that names the wait. Records that another wait confirmed and records answered "Not this" are left out. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- A candidate is never proof, so each stays a question until the person answers it. A record that a wait confirmed matches no other wait. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)
- notSpent totals the last prices of skipped waits as estimates of money not spent. They are never funding. A later Bought replaces the skip and leaves the total. (`Sources/VeyrandiApplication/Purchases/NativeWaitTiers.swift`)

### VeyrandiApplication: Spending challenge

- A challenge tracks progress only. It creates no money and blocks no entry. An allowance of zero is a no-spend period. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- NativeChallengeExpense.amounts hold expenses less refunds in scope, one amount for each currency. No amount is zero. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- Status order is Not available, Over, Unknown, On track. Refunds lower the spent amount. Another currency converts at the rate of today, and the sum rounds once. Without a rate the status is not available, so a partial sum never reads as complete. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- A refund lowers the total but is not a purchase, so the over list leaves it out. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- Refunds above the expenses are not negative spending, so the amount left never exceeds the allowance. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- A day with only a refund is not a spending day. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- A part paid to a payee in scope counts whole. So does a part that carries a tag in scope or belongs to a record that carries one. Otherwise only splits with such a tag, or with a challenge category or its subcategory, count. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- A tag on the record or on the part covers the whole part. A tag on a split covers that split. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)
- A pending Wallet draft has no category and no tag yet. It is in scope for a challenge with a category or a tag. For a payee-only challenge its merchant must name a payee in scope. (`Sources/VeyrandiApplication/Purchases/NativeSpendingChallenge.swift`)

### VeyrandiApplication: Spending commitment

- A commitment changes checks, wait tiers, and alerts. It never blocks an entry. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- A week can touch two months, and a month can touch six Monday weeks. The cap comparison uses these counts. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- A less strict change waits 48 hours. The delay is fixed, and a person cannot choose another. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- A stricter change applies at once. A less strict one (a raise, a shorter wait, a wider period, a pause, or a delete) waits 48 hours. A new change replaces a pending one. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- NativeCapStatus.spent floors at zero so that left never exceeds the limit. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- NativeCapStatus.forecast adds the open planned payments of the category due in the period to the net spending. It floors at zero and rounds once. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- NativeSpendingCommitment.wait is the larger of the tier and each met wait rule, compared in the currency of the rule. A person's own rule is never skipped. When a rule that asks for more days lacks a rate, the line is unavailable and names that rate. After a failed read of the currency settings the line is unavailable. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)
- A cap counts the category and its subcategories from the period start to today. Expenses, fees, retained deposits, and paid interest add, and refunds subtract, each converted at the rate of today. Only the final sum floors at zero. Weeks start on Monday. The forecast adds the open part of each due payment rule. (`Sources/VeyrandiApplication/Purchases/NativeSpendingCommitment.swift`)

### VeyrandiApplication: Wallet capture

- A pending draft is in no total until a person confirms it as an expense. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- A Wallet draft never changes a total. A declined payment, a timeout, or a repeat leaves the totals as they are. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- A repeated trigger for the same payment has the same identity. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- The same amount, merchant, and card within one minute is one payment. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- The same amount, merchant, and card less than a minute apart is one payment, also across a minute boundary such as 12:00:59 and 12:01:01. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- Each inbox entry is its own file with the complete-unless-open class, so the Wallet intent saves a payment on a locked device and reads no stored payment. A repeated trigger is dropped when the inbox is read, not when it is appended, because an append on a locked device cannot read the stored entries. A file that cannot be read now still holds a payment, so it stays. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- A repeated trigger is the same payment even with another capture time. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- The budget line of a Wallet tap reply needs an exact remaining amount in the currency of the payment. Otherwise the reply names no budget. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- The allowance preview divides what the budget has left after the payment over the days left, today included, and rounds once. A payment over the budget gives zero a day. (`Sources/VeyrandiApplication/Purchases/NativeWalletCapture.swift`)
- Confirming a draft uses the entry path. The account must hold the currency of the payment, and nothing is converted. (`Sources/VeyrandiApplication/Purchases/NativeWalletConfirmation.swift`)
- The mark of the payment is a second save in another store. The expense has the identity of the payment, so a confirmation after a lost mark finds the expense and cannot add it again. (`Sources/VeyrandiApplication/Purchases/NativeWalletConfirmation.swift`)
- NativeWalletConfirmation.eventID derives the expense identity from the space and the payment, so the same payment always gives the same record. (`Sources/VeyrandiApplication/Purchases/NativeWalletConfirmation.swift`)
- The identifier is name-based, so the version and variant bits are set by hand. (`Sources/VeyrandiApplication/Purchases/NativeWalletConfirmation.swift`)
- A pending payment whose expense already exists lost its mark. The confirmation marks it and adds no expense. (`Sources/VeyrandiApplication/Purchases/NativeWalletConfirmation.swift`)

### VeyrandiPersistence: Purchase storage

- A stored list that repeats an item is a damaged record. A repeat names no second item, and reading it as one would hide the damage. (`Sources/VeyrandiPersistence/Purchases/PurchaseWireBook.swift`)
- The stored wait end is read back and not calculated again. New time zone data then cannot make the book unreadable. A partly stored field group, a desire outside 1 to 5, and an end before the start are damage. (`Sources/VeyrandiPersistence/Purchases/PurchaseWireBook.swift`)
- A pending change always stores pendingPaused and pendingAt together with its rule. A record with only one of them is damaged. (`Sources/VeyrandiPersistence/Purchases/PurchaseWireBook.swift`)
- Each wait, review, commitment, challenge, and draft has one identity. One record is the purchase of one wait. Two stored reviews of a record would hold two return dates, and neither would be the date. (`Sources/VeyrandiPersistence/Purchases/PurchaseWireBook.swift`)
- The purchase decisions are separate from the ledger, because none of them moves money. (`Sources/VeyrandiPersistence/Purchases/SwiftDataPurchaseDecisionStore.swift`)
- The store refuses to write a book that it cannot read back. One invalid value then never makes every later read fail. (`Sources/VeyrandiPersistence/Purchases/SwiftDataPurchaseDecisionStore.swift`)

### VeyrandiUI: Example book

- The reminder hour comes from the same instant that gives today. The example book then does not read the real clock. (`Sources/VeyrandiUI/Purchases/NativePurchaseReviewSection.swift`)
- The form starts on the day of the book, not on the day of the device clock, until the person chooses a day. (`Sources/VeyrandiUI/Purchases/NativeRefundSection.swift`)

### VeyrandiUI: Money input

- The parser reads the field in the locale. The stored amount is therefore written in the locale. (`Sources/VeyrandiUI/Purchases/NativeCommitmentForm.swift`)
- The parser reads the field in the locale. The stored amount is therefore written in the locale. (`Sources/VeyrandiUI/Purchases/NativePurchasePatternsPage.swift`)

### VeyrandiUI: Privacy

- The app lock covers the screen, so the answer to a check request names no amount either. (`Sources/VeyrandiUI/Purchases/NativePurchaseCheckRequests.swift`)

### VeyrandiUI: Purchase check requests

- A shell that leaves clears only its own preview. The shell of the next book keeps the preview that it set. (`Sources/VeyrandiUI/Purchases/NativePurchaseCheckRequests.swift`)

### VeyrandiUI: Purchase commitments

- A stricter change applies at once. A raise, a shorter wait, a pause, or a delete waits 48 hours and can be cancelled. A commitment never blocks an entry. (`Sources/VeyrandiUI/Purchases/NativeCommitmentsSection.swift`)
- The section opens the form for a new rule itself, because the kind comes from the tapped choice and the sheet of the page has no kind. (`Sources/VeyrandiUI/Purchases/NativeCommitmentsSection.swift`)
- The ruler unrolls only when the change is not older than 5 seconds. A later first view shows the final state. (`Sources/VeyrandiUI/Purchases/NativeCommitmentPendingRow.swift`)
- The form applies the edit to a copy of the commitment and reads its pending change. The rule for a less strict change stays in one place. (`Sources/VeyrandiUI/Purchases/NativeCommitmentForm.swift`)

### VeyrandiUI: Purchase decisions

- Challenge copy is neutral. It has no badge, level, or celebration. (`Sources/VeyrandiUI/Purchases/NativeChallengePage.swift`)
- The challenge status copy is neutral. It has no badge, level, or celebration. (`Sources/VeyrandiUI/Purchases/NativeChallengesSection.swift`)
- The not-spent estimate and the moved funding stay two separate totals. (`Sources/VeyrandiUI/Purchases/NativeMoveToGoalSection.swift`)
- record finds the allocation that the review saved. It uses the allocation of the input, or the newest allocation of the goal made after the sheet opened. A reviewed-again input gets a new identity. (`Sources/VeyrandiUI/Purchases/NativeMoveToGoalSection.swift`)
- A failed mark keeps the review. The next tap then marks the same funding and opens no second one. (`Sources/VeyrandiUI/Purchases/NativeMoveToGoalSection.swift`)
- The review minimum is an amount of the reporting currency. With no reporting currency, a purchase compares in its own currency, so the text is the number alone. (`Sources/VeyrandiUI/Purchases/NativePurchaseAmountInput.swift`)
- The purchase check is read-only. Only Buy now, Wait, Skip, or Save installment plan writes a decision and its purchase plan. (`Sources/VeyrandiUI/Purchases/NativePurchaseCheckForm.swift`)
- The form makes one decision for each open form. A retry after a failed save then writes the same plan and wait. (`Sources/VeyrandiUI/Purchases/NativePurchaseCheckForm.swift`)
- A check line without a basis says why and how to fix it. It never shows 0. (`Sources/VeyrandiUI/Purchases/NativePurchaseCheckLines.swift`)
- save writes the plan first. A failed decision save then leaves a plan that a retry finds and keeps, and never a decision that names no plan. A retry links a record and uses held money once. (`Sources/VeyrandiUI/Purchases/NativePurchaseDecisionWriter.swift`)
- The Not spent and Moved to goals figures are two estimates. Never add them to each other or to Remaining. (`Sources/VeyrandiUI/Purchases/NativePurchaseDecisionsLink.swift`)
- A recorded refund marks the purchase refunded and locks the toggle. The toggle is for a refund made elsewhere. (`Sources/VeyrandiUI/Purchases/NativePurchaseReviewSection.swift`)
- Refunds recorded while the sheet is open are on the stored review. The sheet keeps them. (`Sources/VeyrandiUI/Purchases/NativePurchaseReviewSection.swift`)
- Each change saves the whole book with its revision. A conflict reads the stored book again and keeps the input of the person in the open form. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)
- After a failed save, the reload brings back the stored book but the change is not kept. The failure stays until the next change saves, so a page can say so. A good reload alone does not clear it. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)
- A refund is a separate refund record in the account of the expense, with its payee and category. The review keeps its answer and is marked refunded, which ends its return reminder. (`Sources/VeyrandiUI/Purchases/NativeRefundSection.swift`)
- Ready to decide stays until the person acts. Nothing is decided automatically. (`Sources/VeyrandiUI/Purchases/NativeWaitDecisionSheet.swift`)
- The wait tier comes from the price and the commitments. It is fixed at the start of the wait. (`Sources/VeyrandiUI/Purchases/NativeWaitForm.swift`)
- The form makes one wait for each open form. A retry after a failed save then writes the same plan and wait. (`Sources/VeyrandiUI/Purchases/NativeWaitForm.swift`)
- Wait by price (owner decision 2026-10-16): each row starts a wait at a price in the reporting currency. A price below the first row has no wait. A commitment can only make a wait longer. (`Sources/VeyrandiUI/Purchases/NativeWaitTiersPage.swift`)

### VeyrandiUI: Purchase patterns

- Patterns state facts about the Worth it answers. They state no causes, scores, or advice. A rate needs five answers. (`Sources/VeyrandiUI/Purchases/NativePurchasePatternsPage.swift`)
- The order of categories and payees stays until the next selection. If the rows moved on each answer, the person would lose the thread that gets the new loop. (`Sources/VeyrandiApplication/Purchases/NativePatternBoard.swift`)
- The row of the empty thread is a link that takes no touch, not a disabled link. A disabled row draws its text and its thread at reduced strength, so the count and the dashed loops are hard to see. (`Sources/VeyrandiUI/Purchases/NativePatternThreads.swift`)
- The purchases to review take no touch while the threads change. The first rate adds a line above them, and a second touch at the same place would answer the next purchase with another answer. (`Sources/VeyrandiUI/Purchases/NativePurchasePatternsPage.swift`)
- The switches of the categories to review have a page of their own. On the patterns page, each new question moved the switches from under the finger, and with many categories they separated the questions from the thread that an answer draws. (`Sources/VeyrandiUI/Purchases/NativeReviewCategoriesPage.swift`)
- The page holds its groups while the review sheet is open, so that the new loop is drawn after the sheet closes. (`Sources/VeyrandiUI/Purchases/NativePurchasePatternsPage.swift`)
- All loops have the same step, and the filled loops come first. Thus the length of the filled part is the rate, and threads with different counts are comparable. (`Sources/VeyrandiUI/Purchases/NativeAnswerThread.swift`)
- The line of a loop is not wider than 22 % of its step. With many answers, the full line of `LumenThreadPaint` would close the loops. (`Sources/VeyrandiUI/Purchases/NativeAnswerThread.swift`)

### VeyrandiUI: Purchase reminders

- The session remembers the plan only when the reminders were scheduled. Without permission, a later call tries again. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)

### VeyrandiUI: Refunds

- A foreign purchase returns the amount that the bank credited (owner decision 2026-11-08). (`Sources/VeyrandiUI/Purchases/NativeRefundSection.swift`)
- link lists the refund record on the review. Without it, the next refund could exceed the purchase. (`Sources/VeyrandiUI/Purchases/NativeRefundSection.swift`)

### VeyrandiUI: Sheet hosting

- The sheet clears route before its dismissal action runs. The opened state keeps the route for that action. (`Sources/VeyrandiUI/Purchases/NativeMoveToGoalSection.swift`)
- Put the sheet on the row, not on the Section. On a Section, a modifier applies to its header, rows, and footer, and the sheet closes itself. (`Sources/VeyrandiUI/Purchases/NativeMoveToGoalSection.swift`)
- The List hosts all sheets of the page. On a Section, a modifier applies to its header, rows, and footer, and the sheet closes itself. A row of a List can leave the visible range. (`Sources/VeyrandiUI/Purchases/NativePurchaseDecisionsPage.swift`)

### VeyrandiUI: Wallet drafts

- The envelope line is a preview. The budget and the allowance change only when the draft is confirmed. The envelope comes from the category of the latest expense at the merchant. (`Sources/VeyrandiUI/Purchases/NativeWalletEnvelopeLine.swift`)
- A Wallet draft is not confirmed and is in no total. A confirmation adds one ordinary expense. A rejection removes the draft. (`Sources/VeyrandiUI/Purchases/NativeWalletReviewSection.swift`)
- A payment whose expense is in the ledger lost only its mark. Treat it as confirmed, not rejected. (`Sources/VeyrandiUI/Purchases/NativeWalletReviewSection.swift`)
- After the ledger accepted the expense, leaving the sheet would keep a draft that can add the expense a second time. (`Sources/VeyrandiUI/Purchases/NativeWalletReviewSection.swift`)
- A retry after a failed mark adds no second expense, also after the app closed in between. The ledger names the expense of this payment. (`Sources/VeyrandiUI/Purchases/NativeWalletReviewSection.swift`)

### VeyrandiUI: Wallet inbox

- Wallet payments leave the inbox only after the book saves them. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)
- Payments of another book wait in the inbox until that book is open. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)
- An update that did not run keeps the payments in the inbox. After a save, the code removes only the files of the payments that it merged and of their repeats, so a payment that arrived meanwhile stays. (`Sources/VeyrandiUI/Purchases/NativePurchaseSession.swift`)
