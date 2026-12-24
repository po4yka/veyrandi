# Purchase decisions screen contract

Status: Partly implemented. [calculation-rules.md](calculation-rules.md) gives the code status of each rule; this contract was not compared screen by screen. F-260–F-269 own these surfaces. This contract states content, states, and actions. [DESIGN.md](../../DESIGN.md) decides presentation. The family has no separate tab; its surfaces attach to Add, Plans, Planning, Analytics, Settings, and system surfaces.

## Entry points

- The entry form of Add, in the group of the other ways of entry: "Check a purchase".
- Plans: the empty state and the menu offer "Check a purchase".
- Share sheet: a shared product link opens the check with the name and link filled. It fetches no price ([F-018](../features/records/f-018-share-sheet-capture.md)).
- Shortcuts and Siri: the "Check a purchase" App Intent (F-267). It opens the check sheet with the item, the price, and the category.
- Notifications: wait ended, purchase review, and return window open the matching sheet.

## Check sheet (F-260, F-269)

- **Form:** Name, Price, Currency, Category, Link or note, "Repeats" (period), and "Pay in parts" (number of payments, fee, interest).
- **Effect section:** one row for each line, each with its basis caption:
  - Budget: "{amount} left in {category}" or "Over by {amount}".
  - Daily allowance: before → after.
  - Goal: "{goal}: {n} days later".
  - Work hours: the hours bar and the qualifier "Shown in money terms".
  - Similar purchases: "{n} in {category} in 90 days · {total}". It opens Transactions with that filter.
  - Annual cost: only when "Repeats" is set.
  - Commitment: "Your rule: wait {n} days at or above {amount}" when a commitment makes the wait longer than the tier.
  - Pay in parts: Total paid, Extra cost, "{amount} a month for {n} months" with the split of each payment (principal + fee or interest), and "Pay now {price} · In parts {total}". A note says the app does not estimate fees or interest.
- **Unavailable line:** "Not available", the reason, and a fix action: "Set a budget", "Set a pay basis", or "Add a rate". A line whose owner feature is not delivered shows "Not available". A missing value never shows as 0. The sheet has one "Add a rate" action, also when several lines lack a rate. It opens the manual rate editor with the first missing pair and date filled. After Save the check calculates again and names the next missing rate.
- **Actions:** Buy now, "Wait {tier}", and Skip, with equal visual weight. No action is the default and none uses the one prominent style. Below the lowest tier, Wait is not offered. Buy now first shows the existing match candidates; it opens the filled Expense form only on "Add new", so it creates no duplicate actual. Skip or Buy now from a check that has no wait creates a purchase plan and a wait of zero days with that outcome.
- **States:** complete, partial (no budget, no pay basis, missing rate), over budget, hidden amounts, long name, Russian copy, and the largest text size.

## Waiting list and plan detail (F-261)

- **Plans view "Waiting":** each row shows name, price, and a chip: "{n} days left" or "Ready to decide".
- **Planning block "Waiting":** up to 3 rows. Empty copy: "Nothing is waiting. Check a purchase before you buy."
- **Plan detail, Wait section:** start and end dates, tier, reasons, and the desire rating at start and now, as two marks on a 1–5 scale with text values. Actions: Extend and Decide now.
- **Next action:** "Wait until {date}" before the end; "Decide now" after the end.
- **Statuses:** Waiting, Ready to decide, Bought, Skipped, and Removed. Each status has a word and a symbol, not only a color.

## Decide sheet (F-261, F-262)

- Desire rating (1–5), optional "Reasons" chips, then Buy now, Wait longer, and Skip with equal weight.
- Before the end, one line says "The wait ends {date}." There is no extra confirmation.
- **Skip result:** "Not spent {amount} (estimate)" and "Move to goal". Move to goal opens the existing funding or transfer review. The goal row changes only after Save.
- **Buy now result:** the existing match candidates first, then "Add new" for the filled Expense form. Save closes the form, links the new record to the purchase as Bought, and closes the sheet, with no match card.

## Outcomes and the Not spent figure (F-262)

- **Match card** on record detail and draft review: "Matches waiting item {name}" with Confirm and Not this. Variance shows after Confirm. Two candidates show as two cards; none is selected.
- **Planning lead:** "Not spent {amount} · Moved to goals {amount}" as two labeled figures with the estimate qualifier. They are never added to each other or to Left.

## Review sheet and return window (F-263)

- **Insights:** "Reviews to answer ({n})" opens the list of purchases.
- **Review sheet:** "Worth it?" with Worth it, Not sure, and Not worth it; optional reason chips; "Record a refund" while the return window is open. It opens the existing refund form.
- **Record detail:** a "Return by" field and its reminder line, such as "Reminder on 22 Oct".

## Patterns (F-264)

- **Lead:** the group with the highest rate of all groups, with "{n} of {m} purchases were marked not worth it". It shows only when a group has a rate above zero.
- **Groups:** category, payee, weekday, time of day, or days after income. Categories and payees show the first five and "Show all".
- **Threads:** one row for each group, with its name, "{n} of {m}", the percent, and a thread with one loop for each answer. A filled loop is an answer "Not worth it". Each row links to its records. The [chart spec](../specs/native-charts.md) owns the thread.
- **Not enough data:** "Answers: {n} of 5" with no rate. The thread shows a dashed loop for each missing answer.
- **No answers:** one thread with five dashed loops and "Answers: 0 of 5".
- **Open questions:** the list "Was it worth it?" is below the threads, with its answers in place. While no group has a rate, the switches of the categories to review follow it, also in the Analytics report. When the page opens with no category selected and no purchase to review, the switches are above the list.

## Commitments settings (F-265)

- **Cap rows:** the amount left, "Over by {amount} (actual)", or "Forecast over by {amount}" when planned payments of the period cross the cap.
- **Location:** Settings → This space → "Spending rules" (RU "Правила трат"), next to Payees and rules. A commitment is the term of the data and of these contracts; a screen says "spending rule" ([word list](../design/word-list.md)).
- **No rule:** the two kinds, "Category cap" and "Wait before buying", are two choices, below "Add spending rule", each with the mark of its kind and no progress. A choice opens the form. No paragraph explains the kinds.
- **List rows:** scope and value, then the mark of the kind. Each mark is a thread mark ([section 9](../design/spec/09-visual-system.md)) with the line of `LumenThreadPaint`. A cap has a thread with the spending in the tint and a post at the limit; the part after the post is over. Dashes show a forecast that crosses the limit, and a thread that is all dashes has an unknown amount. The thread does not have the color of the category, because a red category looks like an overspend. A wait has one tick for each day and a ring at its end, and names the purchase whose wait ends first. A head shows the time left of a wait on the days of the rule.
- **Pending change:** a row below the rule has the new rule, Paused, or Deleted, the time until it applies ("in 48 hours"), a ruler of 48 hours that fills, the effective time, and "Cancel change". The rule in force does not change before that time.
- **Form:** kind (Wait at or above an amount, Cap per week or month), scope, value, and for a wait its days (1 to 365). The mark of the rule follows the values. The delay of 48 hours is the same for every commitment and offers no choice. A no-spend period is a challenge with allowance 0, not a commitment.
- **Save:** a stricter edit saves at once. The ruler above the switch Paused states the delay before an edit too. For a less strict edit or a pause, the change moves to the end of the 48 hours, and Save puts it on the list as a pending change. A delete asks for a confirmation that states the delay.
- **Wait by price:** the editor of the wait thresholds, on the same page.

## Challenge page (F-266)

- The form sets the period, the allowance, and the scope: categories, payees, and tags.
- A Planning block card and a challenge page show period, scope, allowance, status (On track, Over, Unknown), the records that changed the status, and "{n} drafts to review" for Unknown.
- No badges, streak flames, or celebration motion. Motion marks a state change only and uses DESIGN.md motion tokens.

## System surfaces (F-267, F-268)

- **App Intent:** "Check a purchase" takes item, price, currency, and category, and asks for a missing price or category. It answers with budget left and allowance after as a check preview in words, and opens the check sheet, which offers Buy now, Wait, and Skip with equal weight. Without a category, the budget line is unavailable. Wait starts a wait only after the user taps it in the sheet; Close writes nothing. Running the intent again writes nothing. A snippet with its own buttons outside the app is deferred; see rule 8 of the calculation rules.
- **Automation recipe:** a setup guide page for an "App is opened" automation. The user builds and turns it on in Shortcuts.
- **Wallet tap feedback:** the reply of the Shortcuts action, "{amount} at {merchant} · {left} left in {budget} · {allowance} a day · Not confirmed", and the same two figures on the draft row in capture review. An event with no amount says "Amount not available. Nothing was saved." Declined and timed-out variants say nothing that claims a payment.
- **Notifications:** wait ended, purchase review, and return window. Notification settings add the topics "Waits", "Purchase reviews", and "Return windows".

## Recovery

- A missing budget, pay basis, saving rate, or rate shows an unavailable line with its fix action. The other lines stay usable.
- A failed save keeps the prior state and the entered values. It does not claim success.
- A failed transfer or funding command leaves the goal and "Moved to goals" unchanged.
- A deleted actual removes its review answer and match. A rejected match card is not offered again for the same pair.
- A cancelled snippet, dismissed automation, or timed-out trigger writes nothing.
- Denied notification permission keeps waits, reviews, and return dates in the app, with an actionable status ([F-066](../features/experience/f-066-reminder-controls.md)).

## Privacy

- Lock-screen and notification text is generic by default, such as "A purchase decision is ready". Amounts, items, and merchants show only with permission and never when amount hiding is on.
- Amount hiding covers the check, the waiting list, Not spent figures, patterns, challenges, and snippets.
- A shared link stays in the plan. Product pages are not fetched. AI explanations follow existing consent ([F-163](../features/ai/f-163-analysis-insights-suggestions.md)).
- Space roles apply to waits, reviews, commitments, and challenges. Removing access clears inaccessible details and derived figures.

## Accessibility

- Use native controls and navigation. Support Dynamic Type up to the largest sizes; long names and amounts wrap, not truncate.
- VoiceOver reads each check line with its value, basis, and unavailable reason. The three actions have equal labels and order: Buy now, Wait, Skip.
- The desire rating is a segmented control with text values 1 to 5. The rating marks have text equivalents.
- Status, over-budget, and estimate qualifiers use words and symbols, not color alone.
- Support keyboard focus and Reduce Motion. Row gestures have visible equivalents.
- UI, e2e, and screenshot checks are required when these surfaces are implemented.
