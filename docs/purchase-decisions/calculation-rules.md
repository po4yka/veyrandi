# Purchase decision calculation rules

Status: Implemented, with the exceptions that each section names. `Sources/VeyrandiApplication/Purchases` implements these rules; each section starts with its code status as checked rule by rule on 2026-11-18, and a rule that no code implements says so with its source. Where this document and the code disagreed, the better variant for the case won and the other side changed; each such choice and its reason is named in the code status. F-260–F-269 own these rules; see the [family overview](README.md). Amounts below are synthetic exact decimals in one reporting currency, EUR. They demonstrate the rules, not advice.

## Common rules

- Use exact decimal amounts. Keep exact fractions until the display boundary, as the [exact numerical contracts](../numerical-contracts.md) require. Money displays with two decimal places.
- Use one reporting currency. An unknown conversion blocks each combined line and names the missing rate, such as "No USD to EUR rate for 22 Oct". When several rates are missing, the text names each source currency, such as "No GBP or USD to EUR rate for 22 Oct". It never shows 0.
- When the currency settings cannot be read, a line that needs a conversion says so instead of naming a missing rate, and the wait is not offered, because the reporting currency is unknown.
- A missing input makes a line "Not available" with one reason. The fix actions are "Set a budget", "Set a pay basis", and one "Add a rate" for the first rate that the sheet lacks; a line that needs a category, a goal, or a saving rate names the reason only, because the form above it holds the fix. A partial result never looks complete.
- A not-spent amount is an estimate. It is not income, savings, or funding. Only a confirmed transfer or `FundingAllocation` changes goal progress.
- A match candidate is never proof. The user confirms each link.
- No rule blocks or makes a payment, and no rule changes an actual.
- A line whose owner is not delivered shows "Not available". Work hours ([F-144](../features/insights/f-144-purchase-wage-equivalents.md)), goal delay ([F-145](../features/insights/f-145-savings-time-equivalents.md)), and annual cost ([F-146](../features/insights/f-146-cumulative-cost-scenarios.md)) are delivered: the check calculates them. The shared-link route ([F-018](../features/records/f-018-share-sheet-capture.md)) stays unavailable until slice 4 ships. See the [delivery plan](../architecture/delivery-plan.md).

The examples share this basis unless a rule states another one. Today is Thu 22 Oct 2026 and the device timezone is Europe/Berlin. The budget period is 1–31 Oct, so 10 financial days remain, including today. The Shopping budget has 50.00 left. The allowance examples use a budget with 620.00 left. The goal "Bike" needs 300.00 more and its date is 30 days away, today included. The selected net pay basis is 18.00 an hour.

## 1. Purchase check lines (F-260)

Code status: implemented in `NativePurchaseCheck.swift` and `NativePurchaseCheckSupport.swift`. Choices: the goal delay follows the code (rate from the goal date; `NativePurchaseGoalDelayTests` pins it), and a repeat always has a period. Changed on 2026-11-18: the allowance capacity is the remaining amount of the budget that covers the category, the same amount as the envelope line, because the app has one budget read for a category and no separate F-034 capacity; the examples below now use one amount for each line (`NativePurchaseRuleExampleTests` pins them). The "Add a rate" action now also covers the goal line and the saving time. A check writes a `NativePurchaseWait` (zero days and an outcome for Skip or Buy now with no wait), which becomes a purchase plan; the code has no `PurchaseDecision` type and no origin field. The check also shows a saving time and the cost over 1, 5 and 10 years, which this document does not define. Words on screen that differ from the examples: the budget gap reads "Not available: No budget covers this category", and the similar line reads "Purchases: 3, 75.00" under the label "Similar purchases in 90 days".

The check is a derived result and is not stored. Closing the sheet writes nothing. Only Wait, Skip, or Buy now writes a record. Skip or Buy now from a check that has no wait creates a wait of zero days with that outcome, which becomes a purchase plan.

**Envelope after.** Envelope after = envelope remaining − price. A negative result shows "Over by".

- 50.00 − 35.50 = 14.50 shows "14.50 left in Shopping". The name is the name of the budget.
- 50.00 − 90.00 = −40.00 shows "Over by 40.00".
- Unavailable: the category Electronics has no budget. The line shows "Not available: No budget covers this category" and "Set a budget". With no category the line shows "Not available: Choose a category".

**Allowance after.** Allowance after = (remaining amount of the budget that covers the category − price) ÷ remaining days of its period including today. The capacity is the amount of the envelope line; the division is the one of [F-034](../features/planning/f-034-forecast-daily-allowance.md). The exact remainder divides, and only the shown value rounds.

- A budget with 620.00 left. Before: 620.00 ÷ 10 = 62.00 a day. After 90.00: (620.00 − 90.00) ÷ 10 = 53.00 a day. The line shows "62.00 → 53.00 a day".
- Negative capacity: with 60.00 left, 60.00 − 90.00 = −30.00. The line shows "0.00 a day · Short by 30.00".
- The Shopping budget with 50.00 left: before 50.00 ÷ 10 = 5.00 a day; after 90.00 the line shows "0.00 a day · Short by 40.00".
- Unavailable: a period with no remaining days has no allowance. A check with no category or no budget has no allowance and gives the reason of the envelope line.

**Goal delay.** The goal is the one with the nearest date, then by name. Its saving rate a day = amount still needed ÷ days to the goal date, today included. Goal delay = price ÷ that rate, in days and rounded up, as in [F-145](../features/insights/f-145-savings-time-equivalents.md).

- "Bike" needs 300.00 more and its date is 30 days away, today included: 10.00 a day. 90.00 ÷ 10.00 = 9, so "Bike: 9 days later".
- 95.00 ÷ 10.00 = 9.5, rounded up to 10 days.
- Unavailable: no goal, or a goal with no date or with nothing left to save, shows "Not available" with the reason.

**Financial independence.** The scenario inputs are in Personal facts › Financial independence: yearly spending, yearly saving, current savings in one currency, the withdrawal rate, and the real yearly return. Veyrandi sets no default for the two rates. The price converts to the currency of the inputs. A price with a repeat is a yearly cost (the price times 52, 12, or 1); otherwise it is a one-time cost. The delay is the time to the target with the cost minus the time without it, as in `IndependenceEngine` and decision 1 of the change `add-life-time-scenarios` (Git history). The line shows the delay in days below one year and in years with one decimal place from one year, and it shows the withdrawal rate and the real return under its title; the amounts of the scenario are on the Financial independence page, which shows the target with no fraction digits. Hide amounts hides the delay and the rates.

- Spending 24,000, withdrawal rate 4%, savings 100,000, saving 20,000, real return 0%: the target is 600,000. A price of 2,000 is a delay of 0.1 years, shown as "37 days later".
- Unavailable: no scenario, no yearly saving after a yearly cost, or a target that savings never reach shows "Not available" with the reason.

**Work hours.** Work hours = price ÷ selected net hourly basis, as in [F-144](../features/insights/f-144-purchase-wage-equivalents.md). The qualifier says "Shown in money terms."

- 90.00 ÷ 18.00 = 5 hours.
- 100.00 ÷ 18.00 = 5.555…; the display rounds half to even to one decimal place, 5.6 hours.
- Unavailable: a missing, zero, or negative pay basis shows "Not available: Set a pay basis", not 0 hours.

**Similar purchases.** Count and net total of expense actuals in the same category or its subcategories, or with the same payee, in the 90 financial days that end today (25 Jul–22 Oct). A record that matches both counts once. Refunds reduce the net total. A net total below zero shows 0.00, because a refund can belong to a purchase outside the window. Transfers and drafts are excluded.

- Shopping expenses of 30.00 on 2 Sep, 45.00 on 20 Sep, and 25.00 on 5 Oct, with a 25.00 refund on 9 Oct for the last one: count 3, net total 30.00 + 45.00 + 25.00 − 25.00 = 75.00. The line shows "3 in Shopping in 90 days · 75.00".
- A 40.00 draft and a 100.00 transfer in the same window are not counted.
- A 40.00 expense and a 50.00 refund: count 1, 40.00 − 50.00 is below zero, so the line shows "1 in Shopping in 90 days · 0.00".
- Unavailable: one of the records is in USD with no rate. The count stays; the net total is unavailable and names the rate.

**Annual cost.** Shown only when "Repeats" is set. Annual cost = the [F-146](../features/insights/f-146-cumulative-cost-scenarios.md) total over 12 months with constant prices.

- 9.99 a month: 12 × 9.99 = 119.88 a year.
- A repeat always has a period (a week, a month or a year: 52, 12 or 1 times a year). With no repeat the line is not shown.

**Currency.** A price in another currency converts with a dated rate before any combined line.

- 90.00 USD at 0.92 EUR per USD on 22 Oct is 82.80 EUR. Envelope after: 50.00 − 82.80 = −32.80, "Over by 32.80".
- Unavailable: with no USD to EUR rate, the envelope, allowance, goal, and work-hours lines are unavailable, and each names the rate. The wait tier is also not offered. The sheet has one "Add a rate" action for the first such line in the order envelope, work hours, goal, similar total, saving time, wait.
- A budget limit is always in the budget currency, because a budget plan rejects another currency. So the limit never lacks a rate. Only records and carry can.
- Similar purchases do not use the price, so a missing rate for the price does not make that line unavailable. The line keeps its own rate rule for its records. Exception: with no reporting currency set, the total uses the price currency, so only then the total depends on the price.

## 2. Wait tiers (F-261)

Code status: implemented in `NativeWaitTiers.swift`, `NativePurchaseBook.swift` and `NativeSpendingCommitment.swift`. Limits of the code: at most 12 tier rows, 1 to 365 days, and the days never decrease as the price rises. Limits of the screens: the decision sheet extends a wait one day at a time ("Wait 1 more day"), a wait that starts from the check takes no rating and no chips (the wait form and the decision sheet take them), and no screen edits the price of a wait, so the fixed-tier rule holds in the model only.

Selected default tiers in the reporting currency. The user can edit the tiers for each space; thresholds must increase from tier to tier.

| Price | Wait |
| --- | --- |
| Below 25.00 | No wait |
| 25.00 to below 100.00 | 1 day |
| 100.00 to below 500.00 | 7 days |
| 500.00 and above | 30 days |

- Boundaries: 24.99 gets no wait, 25.00 gets 1 day, 99.99 gets 1 day, 100.00 gets 7 days, 499.99 gets 7 days, and 500.00 gets 30 days.
- The tier is fixed when the wait starts. A 240.00 item gets 7 days. A later price edit to 80.00 or to 600.00 keeps the 7-day end. The user can extend a wait; the user cannot shorten it.
- The wait ends at the same local time on the end date, in the device timezone. A wait started Thu 22 Oct at 19:30 ends Thu 29 Oct at 19:30. The clock change on Sun 25 Oct makes this 169 elapsed hours; the local end time stays 19:30.
- If the end time does not exist on the end date because of a clock change, the wait ends at the first valid minute after it. A 7-day wait started Sun 21 Mar 2027 at 02:30 ends Sun 28 Mar 2027 at 03:00.
- Extend: the 240.00 wait extended by 7 days ends Thu 5 Nov at 19:30. An extension is 1 to 365 days.
- A wait commitment (rule 6) can require more. With "Wait 14 days at or above 200.00", the 240.00 item gets 14 days, because the stricter value applies.
- Desire rating: 1 to 5 at start and at decision. Reasons: optional chips and a short note. A rating of 4 at start and 2 at decision keeps both values. A missing rating is "Not rated", the first choice of the rating control; a read-only row leaves a missing rating out. The reflection is optional and never blocks a decision.
- Decide early: a decision on Mon 26 Oct records "Decided before the wait ended" and the end date 29 Oct.
- Unavailable: a price with no rate to the reporting currency gets no tier. The check names the rate and offers "Add a rate". A missing price gets no tier.

## 3. Outcomes (F-262)

Code status: implemented in `NativePurchaseBook.swift`, `NativeWaitTiers.swift` and `NativePurchaseReminders.swift`. Choices that follow the code: a candidate also matches by a note that is the name of the wait (the whole note, ignoring case; a name inside a longer note would offer unrelated records for a short name), and the not-spent total is one total for each currency, with no conversion. Fixed on 2026-11-18: a record that got "Not this" is no candidate of that wait on the decision sheet either. A confirmed link is stored as the Bought outcome of the wait with its record, and a refused candidate in the rejected set of the wait; the code has no `PlanActualLink` or `MatchDecision` type here. Deferred: the F-059 state names below; [F-059](../features/planning/f-059-wishlists-warranties.md) is planned for slice 5 of the [delivery plan](../architecture/delivery-plan.md), and a wait shows no "expired" or "postponed" word.

States: Waiting → Ready to decide → Bought, Skipped, or Removed. Ready to decide starts at the end time and stays until the user acts. Nothing skips automatically. Removed records no not-spent amount.

- Deferred with F-059. F-059 states map to this family as follows: postponed is a wait after an extension; expired means that the target date passed and is a qualifier on Ready to decide. Expired is not a skip and creates no not-spent amount.

**Bought.** Buy now first shows the existing match candidates. It opens the filled Expense form only when the user chooses "Add new", so Buy now creates no duplicate actual. A match candidate is an expense actual on or after the wait start (the check date when there is no wait), in the same currency, within ±10% of the last price, and with the same category, the same payee, or a note that is the name of the wait. Variance = actual − last price, as in [F-207](../features/planned-spending/f-207-plan-actuals.md). The user confirms the link; the wait then holds the Bought outcome with that record.

- A wait for 240.00 EUR in Electronics started 22 Oct. The range is 216.00 to 264.00, both included.
- 228.00 EUR in Electronics on 30 Oct is a candidate. After the user confirms it, variance = 228.00 − 240.00 = −12.00, shown as "12.00 below the last price".
- Not candidates: 270.00 on 30 Oct (out of range), 228.00 on 21 Oct (before the start), and 228.00 USD (another currency).
- Two candidates: both show, and no link is made until the user selects one. "Not this" records a separate result, so the same pair is not offered again.
- The user can link a record outside the candidate rule by hand through F-207. That link pays the plan; it does not change the outcome of the wait, so a skipped wait keeps its not-spent amount until the user confirms the record as its purchase.

**Skipped.** Not-spent amount = last price at the decision. It is an estimate and has its own label and total. A skip without a wait also counts; it creates the plan and a wait of zero days with the Skipped outcome.

- A skip at 240.00 shows "Not spent 240.00 (estimate)". A second skip at 35.00 in the same currency makes the total "Not spent 275.00". Each currency has its own total.
- The Bike goal stays 1000.00. No goal, envelope, or balance changes.

**Move to goal.** Opens the existing transfer or funding command of [F-040](../features/planning/f-040-savings-goals.md) and [F-204](../features/planned-spending/f-204-plan-funding.md), prefilled with the amount. Only the confirmed command changes goal progress.

- The user edits the prefilled 240.00 to 200.00 and confirms. The goal shows 1200.00. The Planning figures show "Not spent 275.00 · Moved to goals 200.00". The two figures never add together and never add to Remaining.
- Failure: the transfer fails. The goal stays 1000.00 and "Moved to goals" stays 0.00.

**Later Bought link.** A confirmed Bought link on a skipped item cancels its not-spent amount.

- On 2 Nov the user buys the skipped item for 235.00 and confirms the link. The not-spent 240.00 is cancelled, so the total is "Not spent 35.00". "Moved to goals" stays 200.00, because the transfer is a confirmed record. The variance is −5.00.

## 4. Review and return window (F-263)

Code status: implemented in `NativePurchaseReviews.swift` and `NativePurchaseReminders.swift`. Choices that follow the code: the minimum of 50.00, the 14 days, and the reminder time of 09:00 local time are fixed values; no setting changes them. A linked actual is the record that the user confirmed as the purchase of a wait or a check; a payment linked to the plan in another way is not linked here. Fixed on 2026-11-18: a refund saved from the record page marks the answer refunded, as a refund from the review does; and an open return window whose reminder time has passed says "Reminder time passed" in the list "Was it worth it?", which is the in-app summary of this family. Words on screen that differ from the examples: "A return date cannot be before the purchase."

- Eligible: an actual that the user confirmed as the purchase of a wait or a check is always eligible, at any amount. An expense in a category the user selected is eligible at or above a minimum amount (50.00, a fixed value); the minimum applies only to this branch. In a selected category, a 50.00 expense is eligible and a 49.99 expense is not. A 30.00 actual confirmed for a wait is eligible.
- The minimum is an amount of the reporting currency, so the number alone does not decide for another currency. An expense in another currency compares at the rate of today, rounded as other converted money. With 0.50 EUR for each USD and 1.25 EUR for each GBP, a 60.00 USD expense is 30.00 EUR and is not eligible, and a 49.00 GBP expense is 61.25 EUR and is eligible. With no rate the expense is eligible, so a review is never skipped silently. With no reporting currency selected, the amount compares in its own currency.
- Review time: financial date + 14 days (a fixed value), at 09:00 local time (a fixed value). A 120.00 expense on 10 Oct gets its review on 24 Oct at 09:00. The list in the app shows the review from the start of that day.
- Answers: Worth it, Not sure, Not worth it, and an optional reason. All three count as answered.
- Return window: an optional return-by date on the actual. The reminder is 2 days before it, at 09:00 local time. A return-by date of 24 Oct sends the reminder on 22 Oct at 09:00.
- A recorded refund on the actual removes its pending return reminder, because F-066 replaces obsolete pending reminders.
- If the reminder time has passed when the user saves the date, no late notification is sent. The open return window stays in the list "Was it worth it?" with "Reminder time passed" until the return-by date. A return-by date of 24 Oct saved on 22 Oct at 09:00 or later, or on 23 Oct, shows it. The shared overdue summary of [F-066](../features/experience/f-066-reminder-controls.md) does not list it.
- An edit from 120.00 to 118.00 keeps the answer. A deleted actual removes its answer from all rates.
- A refund keeps the answer and marks it refunded, from the review or from the record page. The user can also mark a refund that is recorded elsewhere. A 120.00 refund on 20 Oct keeps "Worth it". By the default period basis, October spending for the item is 120.00 − 120.00 = 0.00.
- Failure: a return-by date before the financial date is rejected with "A return date cannot be before the purchase."
- Denied notifications: the review stays in Insights as "Reviews to answer".

## 5. Patterns (F-264)

Code status: implemented in `NativePurchasePatterns.swift`; no disagreement. The small-purchases line of the code reads the month of today and only expenses in the currency of the threshold, with no conversion. Days-after-income bands are 0–2, 3–7, and 8 or more.

- Groups: category, payee, weekday, time band, and days after an income actual.
- Time bands use the local time of the record: 06:00 to before 12:00, 12:00 to before 18:00, 18:00 to before 22:00, and 22:00 to before 06:00. Purchases at 23:40 and 01:15 are both in 22–06. A record with a date only goes to "No time".
- Days after income: the days from the latest income actual on or before the purchase date. Income on 1 Oct and a purchase on 3 Oct give 2 days, band 0–2. A purchase on 9 Oct gives 8 days, band "8 or more". With no earlier income, the record goes to "No income before".
- Not-worth-it rate = Not worth it ÷ answered in the group. Show it only with 5 or more answers.
- 4 Not worth it of 6 answered after 22:00: 4 ÷ 6 = 0.666…, shown as "4 of 6 purchases after 22:00 marked not worth it" (67%, rounded half up).
- A group with 5 answers and 3 Not worth it shows "3 of 5" (60%). After the user deletes one Not worth it actual, the group has 4 answers and shows "Answers: 4 of 5" with no rate.
- Small purchases: count and total below a user threshold in a period. With a 10.00 threshold, October has 14 purchases below 10.00 with a total of 86.40. A 10.00 purchase is not below the threshold. Show the facts only, not a projection of savings.

## 6. Commitments (F-265)

Code status: implemented in `NativeSpendingCommitment.swift` and `NativePurchaseCheckSupport.swift`. Choice that follows the code: the rule for a less strict edit below. Implemented on 2026-11-18: the forecast crossing ("Forecast over by"), in `NativeCommitments.status` and the Commitments list; `NativeCapForecastTests` pins the example. A commitment sends no notification of its own: the crossing shows in the Commitments list, and a wait rule shows in the check.

Kinds: a wait required at or above an amount, and a weekly or monthly cap for a category. A no-spend period is a challenge (rule 7) with allowance 0.00, not a commitment. Commitments change checks and alerts; challenges track progress.

- Stricter: a lower cap, a lower wait threshold, or a longer wait. Less strict: a raise, a shorter wait, a pause, a delete, and each change of the category or the currency, because the other category or currency narrows nothing for the first one. A change of the cap period is less strict when it allows more in a week or in a month: a weekly cap allows six times its amount in a month, and a monthly cap allows twice its amount in a week that crosses a month boundary. If any part of an edit is less strict, the whole edit is less strict.
- A stricter change takes effect at once. A less strict change takes effect after a delay of 48 elapsed hours (selected default). The delay is the same for every commitment and the user cannot change it, so no less strict change has a zero delay. The user can cancel a pending change.
- On Tue 13 Oct at 14:00 the user raises a weekly Shopping cap from 100.00 to 150.00. It changes on Thu 15 Oct at 14:00. A cancel on 14 Oct keeps 100.00.
- Lowering the cap from 100.00 to 80.00 takes effect at once.
- Cap crossing uses [F-035](../features/planning/f-035-budget-threshold-alerts.md) logic. In the week of Mon 12 Oct to Sun 18 Oct, 92.00 is spent. A 15.00 expense saves normally: 92.00 + 15.00 − 100.00 = 7.00, "Over by 7.00 (actual)". Planned: with 80.00 spent and a planned 30.00 Shopping occurrence that week, 80.00 + 30.00 − 100.00 = 10.00, "Forecast over by 10.00".
- A planned occurrence is an open payment of a repeating or planned payment rule whose category is the cap category or a subcategory and whose due date is in the cap period. Only the part that no record pays yet counts, so a paid part is not counted twice. The forecast is the net spending up to today plus those payments, rounded once. It shows only while the actual spending is within the cap; 80.00 + 20.00 = 100.00 is not over. A planned payment in a currency with no rate makes the forecast "Forecast not available" with the rate; the spent amount and the amount left stay.
- Cap spent floors at 0.00, so the amount left never exceeds the cap. Refunds net through the period, and only the final sum floors: a 50.00 refund and a later 80.00 expense in the same period give 80.00 − 50.00 = 30.00 spent. A 50.00 refund alone gives 0.00 spent, and a 100.00 cap shows "100.00 left".
- A wait commitment changes the check and the tier. The wait is the larger of the tier and the days of each rule that the price meets. "Wait 14 days at or above 200.00" shows "Your rule: wait 14 days at or above 200.00" for a 240.00 check and offers "Wait 14 days". A 600.00 check keeps the 30-day tier and shows no rule line, because the rule does not change the wait.
- Changing "Wait 14 days at or above 200.00" to "Wait 21 days at or above 150.00" takes effect at once. Changing it to "Wait 7 days at or above 150.00" takes 48 hours, because the shorter wait is less strict, even with the lower threshold.
- A wait rule in another currency compares the price at the rate of today. A rule can change the wait only when its days are more than the tier and more than the days of each rule that the price meets. Such a rule with no rate makes the wait not offered and the line names the rate, so a rule is never skipped silently. A rule with no rate that cannot change the wait needs no rate: with "Wait 3 days at or above 200.00 USD" and no rate, a 240.00 EUR check keeps the 7-day tier.
- Commitments change checks, wait tiers, and alerts. They do not block a payment or an entry. They are different from classification rules in [F-011](../features/records/f-011-classification-rules.md) and from protected reserves.

## 7. Challenges (F-266)

Code status: implemented in `NativeSpendingChallenge.swift`. Choices that follow the code: a missing rate makes the status "Not available" before each other state (`NativeChallengeCurrencyTests` pins it); an unknown day comes only from a pending Wallet capture. Implemented on 2026-11-18: tags in the scope, as [F-266](../features/purchase-decisions/f-266-no-spend-challenges.md) states; `NativeChallengeTagTests` pins the rule.

A challenge has a period, a scope (categories, payees, tags), and an allowance (0.00 or an amount). The scope needs one or more of them. A no-spend period is a challenge with allowance 0.00. The status uses actuals in scope by the default period basis, so refunds reduce spending on their own dates.

- Scope: a part of a record paid to a payee in scope counts whole. A part counts whole when the record or the part carries a tag in scope. Otherwise only its splits count that carry such a tag or have a category in scope or a subcategory of one. With a 50.00 allowance and a tag on the 20.00 split of a 60.00 part, 50.00 − 20.00 = 30.00 is left; a tag on the part counts 60.00, "Over".
- Day states come from actuals, not from check-ins. They reuse only the state names of [F-058](../features/planning/f-058-habit-weekend-savings.md). A past day or today is "avoided" when the scope has no in-scope expense actual that day, and "consumed" when it has one or more or when the allowance is exceeded that day. A day is "unknown" when a pending Wallet capture exists that day (each such capture is in scope of a challenge with a category or a tag, because a draft has neither yet; for a challenge with payees only, the merchant must name a payee in scope) and the day is not consumed. A future day is "upcoming".
- Order: Not available when a rate is missing; else Over when the confirmed net spending is above the allowance; else Unknown when any day is unknown; else On track.
- No-spend October for Eating out, allowance 0.00, cutoff 14 Oct. A 12.50 expense on 14 Oct makes the status "Over" and lists that record. Day states: 13 avoided (1–13 Oct), 1 consumed (14 Oct), 0 unknown, and 17 upcoming (15–31 Oct); 13 + 1 + 0 + 17 = 31 days.
- The user deletes the 12.50 record. The status goes back to "On track".
- One unreviewed 8.00 Wallet draft in scope makes the status "Unknown · 1 draft to review". If the user confirms it, the status is "Over". If the user rejects it, the status is "On track".
- Capped period with a 50.00 allowance: a 60.00 expense and a 15.00 refund give 60.00 − 15.00 = 45.00, "On track · 5.00 left". Net spending of exactly 50.00 is "On track · 0.00 left"; 50.01 is "Over by 0.01".
- For the amount left, net spending floors at 0.00, as cap spent does in rule 6, so the amount left never exceeds the allowance. Refunds net through the period, and only the final sum floors. With a 50.00 allowance, a 15.00 refund and no expense give "On track · 50.00 left", not 65.00. A 15.00 refund and a later 60.00 expense give 60.00 − 15.00 = 45.00, "On track · 5.00 left".
- Corrections, deletions, refunds, and capture reviews calculate the status and the day states again. An avoided day is not money, and a challenge creates no not-spent amount. There are no badges.

## 8. Platform routes (F-267, F-268)

Code status: implemented, with one deferred surface. The App Intent (`App/SystemSurfaces/Intents/CheckPurchaseIntent.swift`) takes the item, the price with its currency, and the category; it asks for a missing price, opens the check in the app, and answers with the check preview in words (`NativePurchaseSnippet.swift`; `NativePurchaseSnippetTests` pins the example). The Wallet draft, the one draft for a repeated event, the budget preview with conversion, the allowance preview, and the reply for an event with no amount are implemented in `NativeWalletCapture.swift`, `NativeWalletEnvelopeLine.swift` and `App/SystemSurfaces/Intents/RecordWalletPaymentIntent.swift` (`NativeWalletReplyTests`). Implemented on 2026-11-18: the category parameter, the price question, the preview, the allowance preview, and the "Amount not available" reply. Fixed on 2026-11-18: the check sheet of the intent was attached outside the shell and had no ledger of the open book; it now sits inside the shell. Changed on 2026-11-18: the previews divide the remaining amount of the budget, as rule 1 does, and an event with no amount saves no draft. Deferred: a snippet view with its own Buy now, Wait, and Skip buttons outside the app. The [family overview](README.md) requires runtime evidence for snippet modes and the confirmation surface on each supported iOS version, and the preview needs the open book, which a system surface outside the running app cannot read. The decisions stay in the check sheet that the intent opens. No run of the intent on a device or a Simulator is recorded yet.

**App Intent.** "Check a purchase" takes item, price, currency, and category parameters. It opens the check sheet in the app with those values and answers with a read-only preview: the budget line, the allowance line, and the decisions that wait in the app. The sheet offers Buy now, Wait, and Skip with equal weight. Each write needs the tap in the app; Wait starts a wait only then.

- Headphones, 90.00 EUR, Shopping, with 50.00 left in the Shopping budget and 10 days left: the preview says "Shopping: 50.00 left · Over by 40.00 after." and "0.00 a day · Short by 40.00.", then "Buy now, Wait, or Skip in Veyrandi.", because 90.00 is in the 1-day tier. The sheet offers Buy now, "Wait 1 day", and Skip.
- 24.99 EUR in Shopping: 50.00 − 24.99 = 25.01, "Shopping: 50.00 left · 25.01 left after." and "From 5.00 to 2.50 a day." (25.01 ÷ 10 = 2.501). Below the first tier the preview says "Buy now or Skip in Veyrandi."
- Tap Wait in the sheet: one wait starts. Close: nothing is written. Running the intent again writes nothing.
- Missing price: the intent asks "What is the price?" and never assumes a value; a price is never 0, so 0 or a negative price asks again. Missing category: the intent asks "Which category?". If the user gives no category, the budget line is unavailable: "Budget not available: Choose a category."
- A missing rate names the rate: "Budget not available: No USD to EUR rate."
- Amount hiding, the app lock, or a book that is not open yet: the preview is generic, "Your check is ready in Veyrandi." The intent needs an unlocked device.
- An "App is opened" run is not evidence of spending. If the user dismisses it, no record or draft exists.

**Wallet tap.** The trigger can time out, repeat, or fire for a declined payment. Feedback uses the draft and says "Not confirmed". Totals use confirmed actuals only. The budget preview of a draft converts as the check does. Without a rate it names the rate, such as "Budget not available: No USD to EUR rate for 22 Oct".

- A 42.80 tap at Cafe Lumen with 100.00 left in Eating out and 10 days left: 100.00 − 42.80 = 57.20, and the allowance preview is 57.20 ÷ 10 = 5.72 a day. The reply says "42.80 at Cafe Lumen · 57.20 left in Eating out · 5.72 a day · Not confirmed". The review row in the app says "57.20 left in Eating out if confirmed" and "10.00 → 5.72 a day if confirmed". The budget stays 100.00 and the allowance stays 10.00 until the user confirms the draft.
- With 620.00 left in the budget: (620.00 − 42.80) ÷ 10 = 57.72 a day. A payment above what the budget has left gives 0.00 a day, never a negative allowance.
- The reply reads the main budget from the last snapshot of the app and names it only when its remaining amount is exact and in the currency of the payment; otherwise the reply is "42.80 at Cafe Lumen · Not confirmed". With hidden amounts, a locked app, or no permission for names and amounts, the reply is "Payment saved for review. Not confirmed." The review row in the app uses the budget of the category of the latest expense at the merchant.
- Declined: the draft stays in capture review with no effect on totals. Rejecting it changes nothing.
- Repeat: the same event creates one draft.
- Timeout: no draft and no feedback. The app does not claim the payment was missed.
- No amount in the event, or an amount of 0 or below: the feedback says "Amount not available. Nothing was saved." and shows no budget line. No draft is saved, because a draft needs an amount; the payment itself is in Wallet, and the user can add it by hand.

## 9. Financing (F-269)

Code status: implemented in `NativePayInParts.swift` and `NativePurchasePlans.swift`. Choices that follow the code: 2 to 120 payments; one reason for each missing field; the saved result is a purchase plan with one stage for each payment. The code also accepts a weekly interval.

Total paid = price + fees + interest. Extra cost = total paid − price. Fees and interest are user inputs; the app does not estimate them. Each future payment is a forecast obligation under [F-034](../features/planning/f-034-forecast-daily-allowance.md) and [F-038](../features/planning/f-038-installment-plans.md). The purchase cost counts once; a principal repayment is not another expense.

- 600.00 in 4 monthly payments from 5 Nov, with a fee of 24.00 that the terms state as 6.00 a payment, and 0.00 interest: total paid 600.00 + 24.00 + 0.00 = 624.00, extra cost 24.00. Each payment is 150.00 principal + 6.00 fee = 156.00, on 5 Nov, 5 Dec, 5 Jan, and 5 Feb. The compare row shows "Pay now 600.00 · In parts 624.00".
- 600.00 in 6 payments with 18.00 stated interest and 0.00 fee: total paid 618.00, extra cost 18.00, 103.00 a payment (100.00 principal + 3.00 interest).
- Rounding follows F-038: 100.00 in 3 payments gives 33.33, 33.33, and 33.34.
- Allowance: the check uses the existing F-034 and F-038 obligation rule unchanged. It adds no allowance formula for financing.
- Unavailable: an empty fee or interest field makes Total paid and Extra cost unavailable with the reason for that field (enter the fee, or enter the interest). A price in another currency than the fee or the interest also makes them unavailable. 0.00 is a valid value.
- Failure: fewer than 2 or more than 120 payments, a negative fee, or negative interest is rejected. The check writes nothing until the user saves; the result is a purchase plan with one stage for each payment.

These rules need observed spec scenarios and tests at the public calculation boundary when each slice is implemented. Use the [domain model](../domain-model.md) and the [logical data model](../data-model.md) for actuals, refunds, funding, and habit terms.
