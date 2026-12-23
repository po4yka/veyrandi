# 0037. Decisions in Planning

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Budget

- A displayed budget and its financial inputs must come from one accepted read. Do not mix values of two reads. (`Sources/VeyrandiApplication/Planning/NativeBudgetAnalysis.swift`)
- Draft period selection follows NativeBudgetPace.currentPeriod: the period with today, else the first period before it starts, else the last one. (`Sources/VeyrandiApplication/Planning/NativeBudgetCheck.swift`)
- A report row names the leaf category. The envelope of a parent category also counts the spending of its descendants. (`Sources/VeyrandiApplication/Planning/NativeBudgetCheck.swift`)
- Cover input keeps the same IDs on retry, so a retry does not create a second move. (`Sources/VeyrandiApplication/Planning/NativeBudgetCover.swift`)
- The rule ID of an envelope stays the same across edits. Limit moves stay attached to it. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- An envelope counts the spending of its descendants. A related category would count it twice, so available() excludes ancestors and descendants. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- A rule without financial effect is no envelope and has no capacity. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- Envelope spending uses the same budget engine and conversion rules as the budget total. It is nil when a gap affects the period. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- The even pace follows the owner decision of 2026-11-09. Planned payments count in full on their due day, and the rest spreads by day. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- The pace series holds the cumulative value of a day from the start of that day (step line). (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- currentPeriod ignores periods without financial effect. Before the first period it returns the first one, and after the horizon it returns the last one. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- The exact pace values come from NativeBudgetAnalysis and BudgetEngine.dailySpending. The series then ends on the spending of the readout. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- A planned payment without a rate leaves the even pace unknown. No line, tick or status shows. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- OverRuns builds the staircase above the limit. A rise starts at the limit when the line crosses it, and a drop back under the limit ends at the limit. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- The budget bar is decorative. The row text carries the amounts for accessibility. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- NativeBudgetBarShares.overflow is infinity when the limit is zero or below and the budget is over, because no part of the track is within the limit. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- When the bar draws the overflow, the whole track represents the spending, so the limit part takes 1/(1+overflow) of it. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- Evaluate the rows off the main actor and once for each read basis. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- singleCategory returns a category only when every inclusion rule selects the same one. It returns nil when a rule includes records without a category. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- The currency of a new budget stays unassigned until the person chooses it. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- A budget with envelopes ignores its limit and uses the sum of the envelope limits. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- envelopeMinimums returns the lowest limit that keeps capacity at zero or more in every retained period. Save keeps a move when its period dates and both envelopes stay, and this function reads the same rule. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- A nil envelope list keeps the previous rules of a budget that never had envelopes. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- An envelope typed by name that matches an active expense category is refused. The envelope chooses that category instead. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- Undo restores the earlier budget only while the budget is still as the write left it. (`Sources/VeyrandiApplication/Planning/NativeBudgetRemoval.swift`)
- With an original, a newer change of the stored budget refuses the removal. (`Sources/VeyrandiApplication/Planning/NativeBudgetRemoval.swift`)
- Every write of a budget or target advances its revision. Equal revision and state mean that no newer change exists. (`Sources/VeyrandiApplication/Planning/NativeBudgetRemoval.swift`)
- Archive refuses while an allocation of the cash target still holds cash. (`Sources/VeyrandiApplication/Planning/NativeBudgetRemoval.swift`)
- margin(after:) gives the amount that remained after a day, or the amount over the limit when that day is over it. It subtracts the exact amounts, so the figure of a selected day of the reserve is not a result of the plotted values. A failed subtraction gives no figure and a record in the failure log. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- The first active expense-limit budget decides. A later budget does not stand in for an incomplete one. (`Sources/VeyrandiApplication/Planning/NativePlanningLead.swift`)

### VeyrandiApplication: Budget bar

- A part shorter than the round-cap height stays hidden. An over budget gives each part half of the gap, and a hidden overflow leaves the whole track to the limit part. (`Sources/VeyrandiApplication/Planning/NativeBudgetBarSegments.swift`)

### VeyrandiApplication: Budget stepper

- The period stepper stops at the period with the earliest record and at the current period or the latest future-dated record (DESIGN.md section 5). A period menu still reaches every period. (`Sources/VeyrandiApplication/Planning/NativeBudgetPaceBounds.swift`)
- The current period always lies between the bounds. A record before the first period belongs to the first period, and one after the horizon belongs to the last. (`Sources/VeyrandiApplication/Planning/NativeBudgetPaceBounds.swift`)
- The bounds scan every record with financial effect, imported history and opening balances included. Call it off the main actor. (`Sources/VeyrandiApplication/Planning/NativeBudgetPaceBounds.swift`)
- The book can be ahead of the read after an edit, and the budget engine refuses a plan that the read does not hold. A view therefore takes the plan and period from the read. (`Sources/VeyrandiApplication/Planning/NativeBudgetPaceBounds.swift`)

### VeyrandiApplication: Cash budgets

- Assigning received cash to an envelope period needs its own explicit review. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetAssignmentPreparation.swift`)
- A retained slot never asks twice for money that it already received. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetFunding.swift`)
- Earlier and current holds can reduce a refill. A later hold does not. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetFunding.swift`)
- A refill follows what is held now, so money that left the period can ask again. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetFunding.swift`)
- Another rule keeps one slot: what the period already received never asks again. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetFunding.swift`)
- inactiveUses lists uses that Core leaves out because the record was removed or corrected below its consumed total. The money of each use stays assigned. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetFunding.swift`)
- A fresh review of a move uses current records and the current financial day. Core refuses a review day that is not today. A missing source is a conflict, and a missing destination is chosen again. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetMovePreparation.swift`)
- Protection stays with the money, so an unprotected source cannot enter a protected envelope. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetMovePreparation.swift`)
- Money moved to an earlier period of the same target is still held through the source period. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetMovePreparation.swift`)
- The unassigned pool never counts expected income or credit. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetPool.swift`)
- Explicit intent creates an envelope owner. Assigning received money is a separate review. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetPreparation.swift`)
- A proposal previews without a change. One confirmation writes all amounts. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetProposalPreparation.swift`)
- Preview rows follow the funding order: higher priority, then explicit order, then stable identity. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetProposalPreparation.swift`)
- Each contribution amount stays explicit. The contribution is not the target balance. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetRule.swift`)
- A raw review intent keeps exact source records until an accepted command resolves it. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetUsePreparation.swift`)

### VeyrandiApplication: Funding rates

- FundingEngine accepts one rate for each currency pair. The rate history holds one rate for each day, so select with NativeGoalAnalysis.selectedRates first. (`Sources/VeyrandiApplication/Planning/NativeBudgetCheck.swift`)
- Funding accepts one dated observation for each pair. Use the Core selection over the retained rate history. (`Sources/VeyrandiApplication/Planning/NativeGoalAnalysis.swift`)

### VeyrandiApplication: Goals

- A separate review assigns received cash to one accepted goal. (`Sources/VeyrandiApplication/Planning/NativeGoalAssignmentPreparation.swift`)
- A protected assignment is released only after an explicit confirmation. (`Sources/VeyrandiApplication/Planning/NativeGoalAssignmentPreparation.swift`)
- The transfer identities stay fixed so a retry of the same review does not create a second transfer. (`Sources/VeyrandiApplication/Planning/NativeGoalAssignmentPreparation.swift`)
- The allocation is new. Dependency freshness binds to the whole accepted generation. (`Sources/VeyrandiApplication/Planning/NativeGoalAssignmentPreparation.swift`)
- A monthly goal suggests its amount once for each month. The suggestion is not money until a reviewed assignment accepts it. (`Sources/VeyrandiApplication/Planning/NativeGoalContributions.swift`)
- Only a reversal keeps a reason, so a withdrawal of everything stays a withdrawal. (`Sources/VeyrandiApplication/Planning/NativeGoalContributions.swift`)
- A goal is an intent. It allocates no cash until a separate assignment is reviewed. (`Sources/VeyrandiApplication/Planning/NativeGoalPreparation.swift`)
- An unfinished goal never shows 100 percent: compactPercent floors the percent. The Overview tile and the goal page read this one function, so the two never show different percents. (`Sources/VeyrandiApplication/Planning/NativeGoalAnalysis.swift`)
- compactPercent throws, and the Overview projection passes the failure on. compactPercentIfAvailable gives no value for the goal page, which shows no mark then and has no error state of its own. (`Sources/VeyrandiApplication/Planning/NativeGoalAvailability.swift`)

### VeyrandiApplication: Money rounding

- NativeBudgetCheck compares exact values. It quantizes displayed amounts half-even once. A missing rate or incomplete calculation skips only the warning that needs it. (`Sources/VeyrandiApplication/Planning/NativeBudgetCheck.swift`)
- NativeBudgetEnvelopeFigures quantizes spent and remaining half-even once for display. They are nil when the spending calculation is incomplete. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- NativeBudgetEnvelopeFigures.available rounds the remaining capacity down to the currency minor units. Cover then accepts every amount that the screen shows. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- Checks use exactRemaining and never the display amount. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- availableAmount rounds down, so a move of this amount never exceeds the exact quantity. (`Sources/VeyrandiApplication/Planning/NativeBudgetEnvelopes.swift`)
- NativeBudgetFigure sets isEstimated when quantization rounded the exact value. The view then shows the approximately-equal sign. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- NativeBudgetFigure.plotted is geometry only. It never becomes a shown or spoken amount. (`Sources/VeyrandiApplication/Planning/NativeBudgetPace.swift`)
- averageMonth is exact. Rows quantize it to the currency scale, half-even, only when the person asks for a month. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- The whole percent rounds half-even. The spoken value is the shown value. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionMonthShare.swift`)
- Row percent values use the largest remainder over the ranked rows, so they add up to 100. The exact ratio stays for the detail. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanMake.swift`)

### VeyrandiApplication: Planned calendar

- A schedule date with no price gives an amount of nil: a gap, never a zero. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- A subscription charge has no payment status, because a schedule does not confirm payment. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- A subscription charge before today counts as handled. An open payment before today is overdue, not handled. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- A day sums each currency separately. Currencies are never added together. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- A subscription date with no price stays a row with no amount, so an incomplete schedule does not disappear. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)

### VeyrandiApplication: Planning drafts

- This initializer restores the exact current draft format. It mints no new owner or operation identity. (`Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift`)
- Raw field text keeps an unfinished entry through draft recovery. It never reaches the command. (`Sources/VeyrandiApplication/Planning/NativeCashBudgetRule.swift`)
- The goal input holds the reserve and monthly values only while both texts are valid. A paused draft keeps the typed text and the switch. (`Sources/VeyrandiApplication/Planning/NativePlanningDraft.swift`)
- Raw input provenance never grants financial execution authority. (`Sources/VeyrandiApplication/Planning/NativePlanningDraft.swift`)
- Editing raw fields cannot replace the retained owner, origin or prepared command. (`Sources/VeyrandiApplication/Planning/NativePlanningDraftContinuation.swift`)
- A raw intent can refer only to its closed owner and original operation, never to another valid command. (`Sources/VeyrandiApplication/Planning/NativePlanningDraftReview.swift`)
- A category typed by name in an envelope is created before the budget, in envelope order. (`Sources/VeyrandiApplication/Planning/NativePlanningDraftReview.swift`)

### VeyrandiApplication: Repeating payments

- The order of checks in NativeOccurrenceAgenda decides the status: a record always wins over a skip, a new date or an overdue day. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- An approved record has no link to remove. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- occurrences returns a payment that was postponed into the window and omits one postponed out of it. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- forecastOccurrences includes bills due outside the window when a future linked record moves cash inside it. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- A link candidate has free amount, the same currency, and a date within 45 days of the due date. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- An archived payment, such as one that Undo import removed, is not shown. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- One pause can span several terms, so pieces that touch become one range. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- The due-date window selects the result, but expansion selects by the nominal slot. Expansion therefore starts at the earliest slot that moved into the window. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- A slot that the rule stopped generating stays only as a record of what was paid. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- With nothing paid, the payment follows the rule and its changes. The next record updates the obligation. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- RecordIndex holds records with financial effect, so a trashed record pays nothing. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceAgenda.swift`)
- The approval receipt keeps the record and plan at the revisions of the save, and the earlier stored entry of the slot. Undo applies only while both revisions are unchanged. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift`)
- A newer change of the record or the plan is not the state that this Approve saved. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift`)
- undoApproval sends the record to Trash and makes the payment pending again in one command. A newer change refuses it. A slot with no earlier entry has none after undo, so the calendar generates it again. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift`)
- A refund or settlement of the record is a newer change, and Trash would take it too, so undo refuses. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift`)
- The earlier record was in Trash at the approval. A restored one can pay something else now. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceApprovalUndo.swift`)
- The ledger checks the whole result with a trial apply, so the form can show a failure before it saves. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommandRecords.swift`)
- A part-paid payment finishes in its own currency, so a new currency starts after it. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommandRecords.swift`)
- A trashed record can come back, so its link counts too. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommandRecords.swift`)
- Terms that an earlier End shrank hold no schedule to go back to, so an End cannot pass them. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommandRecords.swift`)
- Record has no undo: the person moves the record to Trash. Approve has its own receipt, NativeOccurrenceApproval. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- A record and the payment that it settles are in the same ledger command, so a failed save leaves neither. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- A rule without an end date keeps scheduleDays (3650) of schedule. Saving later terms starts a new length. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- saveThisAndLater keeps the amount of earlier payments. A start on or before the current terms replaces them, because no earlier slot stays on them. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- A pause that reaches the start date goes on. A pause with no end date runs to the end of the new terms. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- resume returns slots from the given day. Paused slots stay out, so no backlog appears. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- Terms after the last day stay paused because they make no payment. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- End keeps terms in the plan. Terms that a later edit added shrink to one paused day, so they make no payment. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)
- With nothing paid, the obligation follows a change to this payment. (`Sources/VeyrandiApplication/Planning/NativeOccurrenceCommands.swift`)

### VeyrandiApplication: Subscription costs

- Percent values are whole numbers that add up to 100 across the ranked rows. They are nil in another currency. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- A subscription whose terms mix currencies in the month has no single amount and no row. (`Sources/VeyrandiApplication/Planning/NativePlannedCalendar.swift`)
- Every cost view needs a complete plan. A charge date without a price is a gap, and no view turns a gap into a zero. A Double appears only in views, for geometry. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- A charge dot is large when it is at least 60 percent of the largest planned charge. The native rules keep no currency constant for this. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- A plan with a gap has no reliable month totals, so the calendar is nil. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- The bold test uses exact integer arithmetic: a month is bold when 1200 x month is above 115 x plan total, with no division. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- The large-dot test is 5 x charge >= 3 x largest, which avoids a division. A plan of free charges has no largest charge, so no dot is large. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionCostViews.swift`)
- Cancel stops local tracking after the given day. The subscription is cancelling until then and ended after it. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- Core needs the recurrence anchor on or before the start of the terms, so a dated edit cannot start before the anchor. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- Terms that start on the change day are replaced. Later terms stay, as an announced price does, and the change applies up to the day before the first of them. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- A pause is the decision of the person, so an edit keeps the part of each pause that is inside the new terms. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionEditing.swift`)
- A base that is zero, negative or unavailable has no row, because no share of it exists. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionMonthShare.swift`)
- An incomplete report has no reliable spending or income, so it gives no row. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionMonthShare.swift`)
- A charge date with no effective terms or no price is a gap, never a zero. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlan.swift`)
- Row percent values use the largest-remainder method, so they add up to 100. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlan.swift`)
- A subscription in another currency stays out of the plot and the total. No conversion is invented. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlan.swift`)
- The nominal slot date selects the price terms and is the reported date, as SubscriptionCostEngine does. A moved due date changes neither. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanExpansion.swift`)
- currencies lists only terms that price a day of the scope. A term that ended before the window or starts after the plan end does not decide the currency. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanExpansion.swift`)
- end is the earliest end of the horizon, the schedule and the price terms. It can lie after the window. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanExpansion.swift`)
- When all terms ended, the subscription costs nothing afterwards, so no charge falls after the earliest end. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanExpansion.swift`)
- The engine calculates no cost for an inactive rule or recurrence terms and records a gap. The plan reports every date of such a schedule as a gap, so its total is never a known zero. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanExpansion.swift`)
- A subscription priced in the plot currency enters the total. Any other is listed with its original amount and stays out of the total, because no conversion is invented. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanMake.swift`)
- A row with no priced charge has no share, because an unknown price is not a zero share. A priced row of a free plan has a valid zero share. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPlanMake.swift`)
- Only an active category that an expense can take may color a subscription. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPreparation.swift`)
- Price steps are absent with fewer than two priced terms or with mixed currencies (owner decision 2026-10-11). (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)
- An unknown price is never drawn as a value, so one unknown price removes the chart. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)
- A day that no term covers ends the run on the last day of its term and starts the next run on the next term, so no price is drawn or held where none applies. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)
- The recorded runs hold each step until today or until its run ends. They are empty when every step starts after today. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)
- A run that ends today or before has no planned part, because a price that no longer applies is not planned. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)
- step(onOrBefore:) returns a step only when its term still covers the day. (`Sources/VeyrandiApplication/Planning/NativeSubscriptionPriceSteps.swift`)

### VeyrandiCore: Budget pace

- Owner decision 2026-11-09: each planned payment counts in full on its due day. The rest of the capacity, never below zero, spreads evenly over the calendar days. Values are exact; the caller rounds for display. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEvenPace.swift`)
- Charges follow the budget rules with descendant categories (F-035). The lowest rank wins and an excluding rule drops the payment. A payment without a rate adds a gap and no charge. A planned payment has no tags or contexts, so a rule that selects by them adds a gap. An estimated payment counts at its planned amount. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEvenPace.swift`)

### VeyrandiCore: Budget periods

- A boundary after 9999-12-31 returns nil. A cycle size that overflows still throws. (`Sources/VeyrandiCore/Domain/Planning/BudgetPeriodEngine.swift`)
- The plan reuses exact unchanged date ranges. A closed period cannot be silently removed or repriced. rules replaces the previous rules; nil keeps them. (`Sources/VeyrandiCore/Domain/Planning/BudgetPlan.swift`)

### VeyrandiCore: Budgets

- A card purchase moves funding to the repayment reserve while spending counts it in full. The move must not shrink the capacity a second time. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetCashFunding.swift`)
- An allocation counts when its period lies inside the budget period, or when it has no period and the budget period contains the cutoff. A disjoint allocation belongs to another period. Anything else cannot be attributed without inventing a split. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetCashFunding.swift`)
- Outstanding and assigned amounts depend only on the target allocations, their uses and rates. A gap blocks only when it concerns the source unit or a target allocation currency. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetCashFunding.swift`)
- dailySpending uses the same index and per-entry function as evaluate, so the days add up to the period spending and a gap is the same gap. A day appears only with nonzero net spending. Days after the cutoff are absent. An inactive budget or period gives no value. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetDailySpending.swift`)
- The stored period decides the dates and state, not the copy that the caller holds. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetDailySpending.swift`)
- The context captures every input revision of the input, so a result names exactly what it read. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEngine.swift`)
- A threshold needs a positive stated capacity. Carry alone gives no ratio. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEngineState.swift`)
- Carry is provisional when the period ends after the cutoff or when the carry it received was provisional. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEngineState.swift`)
- A move counts only between two live envelopes. The capacities of a period then add up to the limits. (`Sources/VeyrandiCore/Domain/Planning/BudgetEnvelopes.swift`)
- A rule without financial effect is no envelope. The engine ignores it, so the total ignores it too. (`Sources/VeyrandiCore/Domain/Planning/BudgetEnvelopes.swift`)
- An envelope of a category counts its descendants. No envelope category may be an ancestor of another in the same budget. Otherwise the child spending counts twice. (`Sources/VeyrandiCore/Domain/Planning/BudgetEnvelopes.swift`)
- Cash assignment mode takes its capacity only from funding. An expense-limit mode takes none. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetSpending.swift`)
- Budget spending counts expense, fee, retained deposit, refund (which reduces spending) and paid interest (F-035). Interest that is both paid and received throws. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetSpending.swift`)
- A budget has no share rule. A match through an apportioned link cannot be counted. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetSpending.swift`)
- The period total and the per-day spending both sum through accumulate. The days add up to the period total and a gap is the same gap. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetSpending.swift`)
- An entry without a day on the selected date basis adds a gap instead of spending. (`Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetSpending.swift`)
- The allowance divides capacity over the days left, today included. A negative capacity counts as zero and its deficit is kept apart. Before the period all days count. After it there is no allowance. (`Sources/VeyrandiCore/Domain/Planning/DailyAllowance.swift`)

### VeyrandiCore: Card funding

- readFundingShortage is the shortage of the whole funding read, not of this card reserve. (`Sources/VeyrandiCore/Domain/Planning/CardFundingModels.swift`)
- A duplicate ID keeps the first record, as a linear search would. (`Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardFundingValidation.swift`)
- A binding needs an effective debt repayment target. The reserve rules of an allocation accept any target. (`Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardFundingValidation.swift`)
- The failure stays unthrown until a purchase-side check needs it. Link checks then keep their earlier errors. (`Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardFundingValidation.swift`)
- Coverage runs after every link matches its use. A wrong link then reports a conflict before a cap error. (`Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardFundingValidation.swift`)
- A foreign payment has a paid part and a separate received part with no record tying them. It is unambiguous only when the event has a single paid principal part. (`Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardPaymentEvidence.swift`)

### VeyrandiCore: Classification

- A lower rank wins, as in classification rules. Funding priority ranks the other way: higher is served first. (`Sources/VeyrandiCore/Domain/Planning/Budgets.swift`)

### VeyrandiCore: Forecast

- The balance floor is one reporting amount for all money, so only the reporting path has a floor. A native path holds part of the money, so its floor is zero. (`Sources/VeyrandiCore/Domain/Planning/ForecastRunPaths.swift`)

### VeyrandiCore: Funding

- Higher funding priority is funded first. Classification and budget rank fields order the other way: lower wins. (`Sources/VeyrandiCore/Domain/Planning/Funding.swift`)
- A stored use of a removed record does not count. A new use cannot name a record that spent nothing. (`Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift`)
- A stored use above a corrected record does not count. A new use cannot exceed the record amount. (`Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift`)
- A target that the mutation leaves unchanged keeps its reserve and needs no rate. An allocation counts when it names the target in either run, so a moved or removed allocation is a change. (`Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift`)
- applied keeps the order of uses with financial effect and drops only consumptions after the cutoff. Equal counts therefore mean the same list and the same remainder. (`Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift`)
- Exact sums give the same totals as converting and drawing each reserve. The code converts once per group. (`Sources/VeyrandiCore/Domain/Planning/FundingBackingState.swift`)
- A correction can lower a record below its accepted consumption. Those uses then do not count, and removeExceeded returns the records. (`Sources/VeyrandiCore/Domain/Planning/FundingConsumptionState.swift`)
- Acceptance rejects a new allocation while a shortage exists. A proposal therefore offers no money then. (`Sources/VeyrandiCore/Domain/Planning/FundingProposalState.swift`)
- inactiveConsumption holds records whose accepted consumption does not count, because the record was removed or corrected below its consumed total. The money stays allocated and each shows as a gap. It does not block acceptance. (`Sources/VeyrandiCore/Domain/Planning/FundingRun.swift`)
- Retained accounting can develop a shortage. Structural links remain mandatory. (`Sources/VeyrandiCore/Domain/Planning/FundingUseCatalogValidation.swift`)
- inactive names records whose accepted consumption does not count: a removed record, or a record that a correction lowered below its consumed total. Their money stays allocated. (`Sources/VeyrandiCore/Domain/Planning/FundingUseResolution.swift`)
- A retained deposit is cash-neutral. The deposit exposure already consumed the funding. (`Sources/VeyrandiCore/Domain/Planning/FundingUseResolution.swift`)
- A removed record spent nothing. Its consumption does not count and the money stays allocated. (`Sources/VeyrandiCore/Domain/Planning/FundingUseResolution.swift`)
- Uses accepted earlier in the command count. One command can therefore draw on several allocations of a plan. (`Sources/VeyrandiCore/Domain/Ledger/ReviewedPlanFundingUse.swift`)

### VeyrandiCore: Goals

- A goal release ends only the reservation for the goal. The cash stays in its account. (`Sources/VeyrandiCore/Domain/Ledger/ReviewedGoalRelease.swift`)

### VeyrandiCore: Money rounding

- Coverage is evidence for one aggregate native posting. Quantization occurs once after exact conversion and addition. (`Sources/VeyrandiCore/Domain/Planning/FundingActualCoverage.swift`)
- The total is quantized once, half-even, to the minor unit. It is then comparable with a declared Money amount. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanActualDeposit.swift`)

### VeyrandiCore: Obligation calendar

- The anchor keeps the schedule phase when effective terms or the requested window change. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendar.swift`)
- Weekday numbers use ISO order: Monday is 1 and Sunday is 7. The window selects nominal slots. A postponed due date can fall outside it. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendar.swift`)
- A processed occurrence whose slot no terms generate any more is a recorded fact and stays visible. Pending and failed occurrences hold no outcome and are dropped with their slot. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendar.swift`)
- A slot whose only record is trashed cannot be prepared again. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarPreparation.swift`)
- An override belongs to the nominal slot of its rule. The terms reference in its key is provenance only. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarValidation.swift`)

### VeyrandiCore: Obligation coverage

- A balanced debt or transfer principal component moves value between two sides. CoverageSides ignores its movements on credit accounts, the counter side. Planning validation and the forecast use this one rule. (`Sources/VeyrandiCore/Domain/Planning/CoverageSides.swift`)

### VeyrandiCore: Obligations

- A dispute is tracked apart from settlement. It may cover any part of the standing claim: the due amount less waived and cancelled amounts, paid or open. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift`)
- Coverage of a record without financial effect pays nothing and is reported. Such a component is not in available. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift`)
- Coverage that does not count, because its record was removed or corrected below the total of its coverage, shows as a gap. The amount stays to pay. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift`)
- Coverage counts as paid only when its actual is dated on or before asOf. All supplied coverage must still fit the available actual amounts. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift`)
- A removed record, or a record corrected below the total of its coverage, pays nothing. Coverage of a record that does not exist is still an error. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift`)
- On a read, coverage of a removed record does not count, and neither does every coverage of a record below their total. Acceptance uses validateActualCoverage, which refuses both. (`Sources/VeyrandiCore/Domain/Planning/Obligations.swift`)

### VeyrandiCore: Performance

- The capture builds one list of inputs. Repeated capturing calls would check and sort every input again. (`Sources/VeyrandiCore/Domain/Planning/CardFundingCapture.swift`)

### VeyrandiCore: Plan costs

- The engine prices a component from quantity times unit price, or from the estimate range, never both. (`Sources/VeyrandiCore/Domain/Planning/CostComponents.swift`)
- The hierarchy check walks each chain once. A component verified by an earlier chain stops the walk, and the current path detects a cycle. Space and variant are compared per edge. (`Sources/VeyrandiCore/Domain/Planning/CostComponents.swift`)
- horizon is the period that the estimate describes. A comparison needs both sides to name the same period. (`Sources/VeyrandiCore/Domain/Planning/PlanCostEngine.swift`)
- The latest estimate observation up to the cutoff day prices a component. (`Sources/VeyrandiCore/Domain/Planning/PlanCostEngine.swift`)
- A tax base that is not a tax of this evaluation is final: it is known or unavailable. (`Sources/VeyrandiCore/Domain/Planning/PlanCostEngine.swift`)
- A revision with effect cannot name a component priced by a unit price. A unit price and an estimate range exclude each other. (`Sources/VeyrandiCore/Domain/Planning/PlanCostRevisions.swift`)
- The effective revision is the one with financial effect, observed before the end of the cutoff day, with the latest observation. Ties go to the higher record revision, then the lower ID. (`Sources/VeyrandiCore/Domain/Planning/PlanCostRevisions.swift`)
- The price of an included child changes the totals only when it moves a deposit. result reports that gap. (`Sources/VeyrandiCore/Domain/Planning/PlanCostState.swift`)
- A trashed, unselected or dropped base component makes the tax unknown, never lower. An included child is already part of its parent price, so a base that lists both counts it once. (`Sources/VeyrandiCore/Domain/Planning/PlanCostState.swift`)
- Only a child that moves value between a deposit and a non-deposit changes the totals. (`Sources/VeyrandiCore/Domain/Planning/PlanCostState.swift`)
- Interval subtraction pairs the low bound of the left range with the high bound of the right range for the lowest result. (`Sources/VeyrandiCore/Domain/Planning/PlanCostState.swift`)

### VeyrandiCore: Planning validation

- The order is by space and component identifier text. Errors then do not depend on hashing. (`Sources/VeyrandiCore/Domain/Planning/PlanningValidation.swift`)

### VeyrandiCore: Plans

- Entries sort by actual identifier. The first defect found then does not depend on hashing. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanActualDeposit.swift`)
- The returns and retentions of a cost with an exposure are valued from its accepted settlements. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanActualEngine.swift`)
- A removed record, or a record corrected below the total of its links, keeps its links, but they pay nothing. The function removes them and adds one gap for each. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanActualEngine.swift`)
- A refund beyond the payments of its cost is data that the totals cannot explain. The code reports it and does not clamp it. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanActualState.swift`)
- Completion uses the same rule as the plan cost engine: an effective plan cannot select a variant without effect. (`Sources/VeyrandiCore/Domain/Evaluation/PlanActuals/PlanCompletionEngine.swift`)

### VeyrandiCore: Recurrence

- The largest every per unit is the span of the representable years 1 to 9999. A larger value can never produce a second slot. The limit keeps seek arithmetic far from integer overflow. (`Sources/VeyrandiCore/Domain/Planning/Recurrence.swift`)
- The terms record is provenance of a slot. The economic identity is the rule and slot. (`Sources/VeyrandiCore/Domain/Planning/Recurrence.swift`)
- The economic identity of an effective occurrence is its rule and slot. The terms reference is provenance only. (`Sources/VeyrandiCore/Domain/Planning/Recurrence.swift`)

### VeyrandiCore: Repeating payments

- A skip or a new due date is an override, so the slot of the rule never moves. An occurrence exists only for a slot with a payment. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- An override amount replaces the amount of the terms of its slot, so it has their currency. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- A repeating payment is money that the person pays, and it owns its obligations. The stored record holds neither direction nor owner, so another value would not come back from the store. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- A corrected record smaller than its links pays them in the order they were made. One record never pays more than it holds. A trashed record pays nothing. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- An approved record is used in full, and a link on it comes on top. A trashed record uses nothing. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- An approved entry owns no obligation and no link. Undoing its approval trashes the record in the same command and can then take the entry out. An entry with a live record stays. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- A retired link keeps its trashed state. History then shows what it paid. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- An approved record is used in full. It cannot also pay a link or a second occurrence. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- Only a new or changed link or approved record is checked. A later correction of a record must stay possible, so a read limits a link to what the record holds at that time. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- An edit cannot lower a due amount below what its links already pay. The remaining amount would be negative. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)
- A link that its record pays in part counts for the same part of its obligation amount. A link in another currency stays in the obligation currency. (`Sources/VeyrandiCore/Domain/Planning/RepeatingPayment.swift`)

### VeyrandiCore: Storage

- Typed planning records share the accepted generation and atomic save of the ledger. (`Sources/VeyrandiCore/Domain/Planning/BudgetPlan.swift`)

### VeyrandiCore: Subscription cancel

- SubscriptionCancellation stores the last tracked day and the end of the terms before the cancel, so Keep can restore them. A cancel that removed a later term or pause cannot be kept. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionProfile.swift`)
- The terms end on the cancel day. The subscription is cancelling until that day and ended after it. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionProfile.swift`)

### VeyrandiCore: Subscription cost

- A month is the mean Gregorian month of 146097 / 4800 days. With .skip, only the slots that the 400-year cycle keeps count. A schedule of every N months or years counts only the slots on its stride from the anchor. Without an anchor, all months or years count. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionNormalization.swift`)
- A nil monthly or yearly cost means the current terms have no price. An unknown price is not a zero. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionPortfolio.swift`)
- SubscriptionCostLine counts the charges of a year from the recurrence, not from the planned dates. The planned dates end with the horizon of the plan, and the yearly cost does not. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionPortfolio.swift`)
- SubscriptionExposure keeps totals per currency. The code assumes no rate between currencies. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionPortfolio.swift`)

### VeyrandiCore: Subscription discovery

- dominantCadence takes the cadence of all dates, or of the longest run that has one. A one-off purchase of a similar size must not break the series. The run must hold more than half of the dates and at least three, so three chance-spaced purchases are no subscription. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionDiscoveryCadence.swift`)

### VeyrandiCore: Subscription overlap

- SubscriptionKind.allowsOverlap is false only for other and insurance. Duplicates of the other kinds are normal, so they never form an overlap. (`Sources/VeyrandiCore/Domain/Planning/SubscriptionProfile.swift`)

### VeyrandiCore: Subscriptions

- Forecast clock and original facts are independent of later display settings. (`Sources/VeyrandiCore/Domain/Ledger/ReviewedSubscriptionOwner.swift`)
- A link without financial effect, or a link of another subscription, needs only a known owner and actual. The other subscription own evaluation checks its association. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionActualValidation.swift`)
- A record with an active subscription link is already matched. It is not a candidate. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionChargeCheck.swift`)
- The calendar expands only an active rule and active terms. Anything else would read as a known zero. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionCostEngine.swift`)
- The nominal slot date selects the price term and is the reported date. A moved due date changes neither. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionCostEngine.swift`)
- Terms that all ended before the date mean the subscription costs nothing then. A hole or a start after the date stays unknown. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionCostState.swift`)
- A charge starts a new amount cluster when it is more than four times the smallest amount of the current cluster. A variable price stays together and a one-off purchase of a very different size does not. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionDiscovery.swift`)
- A monthly series sits on its largest observed day, or on the last day of a month that is shorter. (`Sources/VeyrandiCore/Domain/Evaluation/SubscriptionAnalysis/SubscriptionDiscovery.swift`)

### VeyrandiCore: Time zones

- ClockResolver takes the local day from the proleptic Gregorian day index. The result does not depend on the 1582 cutover of Foundation Calendar. The zone offset comes from secondsFromGMT(for:), which also reports offsets with seconds. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarClock.swift`)
- A repeated local time selects the earlier instant. A missing local time moves to the first valid instant. (`Sources/VeyrandiCore/Domain/Planning/ObligationCalendarClock.swift`)
- A financial day starts at UTC midnight. FinancialDate has no zone, and UTC keeps the result independent of the device zone. (`Sources/VeyrandiCore/Domain/Planning/PlanCostRevisions.swift`)

### VeyrandiPersistence: Planning drafts

- Planning drafts have a separate local lifecycle. SwiftDataPlanningDraftStore never accepts financial commands. (`Sources/VeyrandiPersistence/Planning/SwiftDataPlanningDraftStore.swift`)

### VeyrandiPersistence: Planning storage

- A stored period needs its budget. A damaged period fails the read and does not become no period. (`Sources/VeyrandiPersistence/Planning/PlanningWireFundingInputs.swift`)

### VeyrandiUI: Accessibility

- UIKit owns the toolbar title and its foreground together at this native accessibility boundary. (`Sources/VeyrandiUI/Planning/NativeBudgetEditButton.swift`)

### VeyrandiUI: Accessibility contrast

- The destructive role alone draws system red at 3.5:1 on a light row. The token color meets the 4.5 floor. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetRemoveSection.swift`)

### VeyrandiUI: Accessibility layout

- At an accessibility text size one line has no room, and the Expand label would break between its letters. (`Sources/VeyrandiUI/Calendar/NativePlanningAgendaSection.swift`)
- The 44 pt target reaches over the card padding through a negative padding, so the header line keeps the height of its text. (`Sources/VeyrandiUI/Planning/NativePlanningLeadSection.swift`)
- The spoke label keeps its 44 pt target. Its text stops growing at the first accessibility Dynamic Type size. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanChart.swift`)

### VeyrandiUI: Amount display

- The shared input text has no grouping, so the parser reads it in each locale. (`Sources/VeyrandiUI/Planning/NativeBudgetForm.swift`)

### VeyrandiUI: Budget Undo

- The notice has no timer. It stays until the next budget write or a dismiss. An Undo with an unknown save outcome keeps the notice until a retry settles it. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetUndoNotice.swift`)
- A retry of an Undo sends the same command, so it cannot apply twice. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetUndoNotice.swift`)
- A failed Undo stays a reviewed command that Unfinished changes can save later. A notice that goes away takes the command back, so an Undo that the person no longer sees cannot apply. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetUndoNotice.swift`)
- A newer budget write ends the Undo of an older one, so the Planning notice never reverses the wrong write. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetAssignmentForm.swift`)
- A newer budget write ends the Undo of an older one, so the Planning notice never reverses the wrong write. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetUseForm.swift`)

### VeyrandiUI: Budget commands

- Removing a budget uses one reviewed command. A retry sends the same command, so it cannot apply twice. While the save outcome is unknown, the page cannot close. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetRemoveSection.swift`)
- A failed or unknown removal stays a reviewed command that Unfinished changes can save later. The page settles it first when it leaves. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetRemoveSection.swift`)
- The settle task keeps the session and the notice after the page closes, so a stored removal still posts its Undo. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetRemoveSection.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained, for example when its stage failed. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/Planning/NativeBudgetSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/Planning/NativeCashBudgetAssignmentSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetReviewSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/Planning/NativeCashBudgetSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/Planning/NativeCashBudgetUseSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/Planning/NativeGoalAssignmentSubmission.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningSubmission.swift`)
- A failed Undo keeps its command, and a retry sends that command again. Only a conflict, which the store can never apply, is taken back and prepared again from the current read. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionLifecycleForm.swift`)
- A conflict for a command that the ledger does not keep means that the command was never retained. Nothing can apply it, so the owner may prepare again or close. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionSubmission.swift`)

### VeyrandiUI: Budget pace

- The Cumulative spending section and the days page take their pace from NativeBudgetPaceOutcome. The chart and its list therefore read the same result. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceDaysPage.swift`)
- NativeBudgetPaceOutcome.load scans the records. Call it off the main actor. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceDaysPage.swift`)
- The days page takes the pace of the route period from the current financial read, off the main actor, and discards a stale result. A missing budget or period, or an uncalculable pace, shows Unavailable and never another period. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceDaysPage.swift`)
- The plot draws the planned-aware even-pace line as a thin neutral line (owner decision 2026-11-09) and no area fill. Hidden amounts keep only the baseline and two fixed gridlines on a fixed scale. (`Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`)
- The even-pace amount counts a planned payment in full on its due day. The rest of the limit spreads by day. The readout speaks the value, so the line itself is not spoken. (`Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`)
- The audio graph counts days from the start of the period. Every spoken value is the formatter text of the exact amount. Hidden amounts give an empty graph that says so. (`Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`)
- The section computes the projection off the main actor once for each read basis and period, and discards a stale result. A quick period step keeps the old chart until the new one is ready, so the marks and the title change together. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceSection.swift`)
- A cancelled load can end after its successor started. Only the current load clears the progress flag. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceSection.swift`)

### VeyrandiUI: Budget reserve

- The reserve gets the plotted values of NativeBudgetPace as geometry only. Each text and each spoken value comes from NativeBudgetPaceText of the exact amount. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- The adapter gives the even pace line to the mark only when the line has one value for each day of the period. With a different count, or with no even pace, the tracks end on a straight line from the limit to zero. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- The mood of the mark is deficit over the limit, neutral when the spending is ahead of the even pace and within the limit, and surplus in each other state, also with no even pace. The Planning root gives the same mood to its light, so the mark and the light agree. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`, `Sources/VeyrandiUI/Destinations/PlanningRoot.swift`)
- A tap selects a day, and a tap on the selected day clears the selection. A scrub needs a press of 0.25 s first, as on the Upcoming runway and the hem, because the block is a row of a list and a swipe on the mark must scroll the page. The end of a scrub clears the selection. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- A tap after today selects nothing. A scrub that goes after today stays on the last day with data, so the readout does not go away while the finger is down. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- The mark draws left to right and mirrors as one image for a right-to-left reading direction. The gesture is outside the mirror, so the day of a touch comes from the mirrored place. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`, `Sources/VeyrandiUI/DesignSystem/LumenReserveMark.swift`)
- The mark and its date axis are one accessibility element with the adjustable action. A decrement goes one day back from today, and an increment on the last day clears the selection, so the value is the summary of today again. The selection goes away when the count of days changes or the amounts hide. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- The date axis is a layout of its own. The word Today is below the place of today and stays inside the width. The start date has no ink while today is in the first 30 % of the period, and the end date has none while today is in the last 30 %, so that Today does not cover a date; each of them keeps its place in the layout. The axis does not show at an accessibility text size, and it does not show when today is not in the period. (`Sources/VeyrandiUI/Planning/NativeBudgetReserve.swift`)
- The card holds the selected day, because three parts read it: the figure shows the margin after that day with its date, the reserve dims the part after it, and the line of the spending of the day replaces the even pace line. (`Sources/VeyrandiUI/Planning/NativeBudgetLeadCard.swift`)

### VeyrandiUI: Budgets

- The budget bar has no even-pace tick, because the domain model defines no even-pace basis. (`Sources/VeyrandiUI/Planning/NativeBudgetBar.swift`)
- The budget bar has one height, 8 pt, and no ink bleed. The reserve replaced the 14 pt bar of the main budget block, and the ink bleed plays on the reserve. A budget row changes at once. (`Sources/VeyrandiUI/Planning/NativeBudgetBar.swift`)
- The loader evaluates budgets off the main actor and drops a stale result. A newer read basis or day cancels the older task, and a result whose basis is no longer the ledger read is not shown. (`Sources/VeyrandiUI/Planning/NativeBudgetBarLoading.swift`)
- The Check warnings never change whether Save is available. (`Sources/VeyrandiUI/Planning/NativeBudgetCheckSection.swift`)
- The completion shows the values of the receipt of the operation, not of the draft. (`Sources/VeyrandiUI/Planning/NativeBudgetCompletion.swift`)
- Cover changes nothing before the confirmed save. A failed save keeps the input for Retry. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- Cover tells amounts, so hidden mode closes the form before the person confirms. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- targetGone is true only for a loaded read without the target envelope. While the read loads, the target is not gone. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- The move may be stored already, so an unknown outcome never says that nothing changed. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- A failed move stays as a reviewed command that Unfinished changes can save later. Closing the sheet takes the command back first, because the person did not ask to keep it. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- A changed source makes the reviewed move stale, so the person reviews it again. Any other failure retries the same command, so it cannot apply twice. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- reviewAgain settles the reviewed move without a resend. A stored move closes the sheet. A discarded move returns to the first step with the same input and a new operation. (`Sources/VeyrandiUI/Planning/NativeBudgetCoverForm.swift`)
- A removed budget is archived. A route or link that still names it shows Unavailable. (`Sources/VeyrandiUI/Planning/NativeBudgetDetail.swift`)
- Hidden mode shows the envelope names only and no Cover, because the status and the action tell the amounts. (`Sources/VeyrandiUI/Planning/NativeBudgetEnvelopeFiguresSection.swift`)
- The page presents the Cover sheet. A sheet on a list section does not present reliably. (`Sources/VeyrandiUI/Planning/NativeBudgetEnvelopeFiguresSection.swift`)
- Presentations sit on the buttons. On a form section they do not present reliably. (`Sources/VeyrandiUI/Planning/NativeBudgetEnvelopeSection.swift`)
- takenNames lists the names that a typed category cannot take. The save refuses them (NativeBudgetPreparation), so the picker does not offer them. (`Sources/VeyrandiUI/Planning/NativeBudgetEnvelopeSection.swift`)
- Save needs every text valid. The Check group reads what is valid now, so a limit that is still being typed counts as no limit there. (`Sources/VeyrandiUI/Planning/NativeBudgetFormAmounts.swift`)
- With envelopes, the budget limit is the exact sum of their limits. (`Sources/VeyrandiUI/Planning/NativeBudgetFormAmounts.swift`)
- NativeBudgetPreparation refuses a cap that is not positive, so Save does not offer it. (`Sources/VeyrandiUI/Planning/NativeBudgetFormAmounts.swift`)
- The Remaining or Over label tells whether the budget is over, so hidden amounts hide the label with the amount (DESIGN.md section 12). (`Sources/VeyrandiUI/Planning/NativeBudgetLeadCard.swift`)
- The even-pace line shows the warning symbol only when spending is ahead of pace. An over budget, an unknown pace (planned payment with no rate), and hidden amounts show nothing. (`Sources/VeyrandiUI/Planning/NativeBudgetLeadCard.swift`)

### VeyrandiUI: Cash budget

- An allocation that was used, released, or moved in full has nothing left to act on. The row shows what remains, not what was first assigned. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetDetail.swift`)
- The pool never counts expected income and credit. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetDetail.swift`)
- A new move review takes the current records and the current financial day. Core refuses a move whose review day is not today, and a changed source record makes the stored review a conflict. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetMoveForm.swift`)
- A new proposal review takes the current financial day. Core refuses a proposal whose review day is not today, so a draft resumed on a later day could never save with its stored day. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetProposalForm.swift`)

### VeyrandiUI: Charts accessibility

- Two subscriptions can share a name. The audio graph needs one category for each spoke, so the names are made unique. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanChart.swift`)

### VeyrandiUI: Goal commands

- A save with an unknown outcome keeps its command. A retry sends the same command again, not a new one. (`Sources/VeyrandiUI/Goals/NativeGoalContributionSection.swift`)
- Each Save prepares a new command under the operation of the sheet. A refused command must leave no kept review, so commitOnce takes it back. Only an unknown outcome keeps its command, and the next Save sends it again. (`Sources/VeyrandiUI/Goals/NativeGoalContributionSection.swift`)

### VeyrandiUI: Goal reached moment

- The goal page owns the trigger of the moment, not the lead card. The card is a row of a lazy list, and on a phone the Assign cash control is one screen below it, so at the time of the funding the row is off screen and can hold no state. The page records the percent as the funding surface opens and compares it as the surface closes. (`Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`)
- The page scrolls to the lead card before the moment, for the same reason: without the scroll the moment plays off screen. (`Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`)
- Only a funding on the goal page gives the moment. A goal that another cause brings to its target (a sync, a change of the target, a new rate) shows the still reached state, because the person did nothing at that time. (`Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`)
- Hidden amounts give no moment. The mark shows no share there, and a moment would tell that the goal is reached. (`Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`)
- The card keeps the picture from before the funding while the surface is open, while the earlier percent is recorded, and while the moment is pending. The three conditions make one value, frozen: between the close of the surface and the start of the moment the page has one update in which only one of them is true. (`Sources/VeyrandiUI/Goals/NativeGoalDetail.swift`)
- The card holds the shown percent in its own state. The value of the page changes at the save, before the surface closes, and the card must show the earlier percent until the light closes the way. (`Sources/VeyrandiUI/Goals/NativeGoalLead.swift`)
- finish puts the card in the still reached state at the end of the moment and at each cancel, so a cancelled task leaves no mark that is half closed and no pending moment. (`Sources/VeyrandiUI/Goals/NativeGoalLead.swift`)
- Reduce Motion shows the reached state at once. Dim Flashing Lights, Increase Contrast, and a stopped loop gate (Low Power Mode, a hot thermal state, a scene that is not active) keep the close of the light and the check, with no film. (`Sources/VeyrandiUI/Goals/NativeGoalLead.swift`)

### VeyrandiUI: Hidden amounts

- NativeBudgetMoneyField shows no saved text in hidden mode. It shows only what the person typed while the field has focus. (`Sources/VeyrandiUI/PlanningFields/NativeBudgetMoneyField.swift`)
- The over-budget summary sentence does not exist in hidden mode, because the category chip is chosen by rank and would disclose amounts. (`Sources/VeyrandiUI/Planning/NativeBudgetOverSentence.swift`)
- Hidden mode uses the fixed domain 0...1, so the gridlines say nothing about the amounts. (`Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`)
- The limit and today rules are guides of the amounts. They hide with the amounts, and only the baseline stays. (`Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`)
- Each warning, and its absence, tells a comparison of amounts. Hidden mode shows one row instead. (`Sources/VeyrandiUI/PlanningFields/NativeBudgetWarningText.swift`)
- The deficit row stays at zero in hidden mode, so hidden amounts do not tell that the net cash is negative. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetDetail.swift`)
- Hidden mode masks status comparisons, so the shortfall rows do not appear there. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetMoveForm.swift`)
- Hidden amounts hide the budget name in the lead header too, as the budget rows do. (`Sources/VeyrandiUI/Planning/NativePlanningLeadSection.swift`)
- A repeating payment name can contain an amount. Hidden mode uses a neutral word, as for budgets and goals. (`Sources/VeyrandiUI/PlanningFields/NativeRepeatingPaymentText.swift`)
- The section names do not depend on the amounts. A name that appeared only when the month has a base would reveal that base. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionCostViews.swift`)
- Hidden mode orders the plan rows by name, so the order does not describe the amounts. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionPlanRows.swift`)

### VeyrandiUI: Keyboard layout

- The viewport uses native scroll insets once, after keyboard and footer layout reach the scroll view. (`Sources/VeyrandiUI/Planning/NativeBudgetInputViewport.swift`)

### VeyrandiUI: Localization

- One localized phrase keeps number agreement in both supported languages. (`Sources/VeyrandiUI/PlanningFields/NativeBudgetCycleLabel.swift`)
- Each budget warning is one catalog sentence with its amounts as arguments, because Russian puts the words around the amounts in another order. (`Sources/VeyrandiUI/PlanningFields/NativeBudgetWarningText.swift`)
- NativeSubscriptionCostPhrases is in a platform-neutral file, so host tests read the assembled text in both languages. The caller formats what only the platform can format and passes the text. An amount comes as Money, so this type decides the approximate sign. (`Sources/VeyrandiUI/SubscriptionCharts/NativeSubscriptionCostPhrases.swift`)
- Price changes follow as one list joined by the list format of the language, so the clause is not repeated for each change. Each sentence is a whole phrase of the catalog. (`Sources/VeyrandiUI/SubscriptionCharts/NativeSubscriptionCostPhrases.swift`)
- A Russian date ends with an abbreviation. Localizer.endingOnce keeps the final period of the plan-end sentence from doubling. (`Sources/VeyrandiUI/SubscriptionCharts/NativeSubscriptionPlanReadout.swift`)
- The system interval format keeps the month names in the grammatical case of the language. (`Sources/VeyrandiUI/SubscriptionCharts/NativeSubscriptionPlanReadout.swift`)

### VeyrandiUI: Money formatting

- Every amount in the pace chart text comes from the amount formatter of the exact value (Localizer.money, OverviewPresentation.spoken). The plotted Double never reaches a text. (`Sources/VeyrandiUI/Planning/NativeBudgetPaceText.swift`)
- Every spoken value of the charge stream audio graph is the formatter text of the exact amount. The Double that places the point is never spoken. (`Sources/VeyrandiUI/SubscriptionCharts/NativeChargeStream.swift`)
- NativeRadialPlanItem.value is geometry only. The texts come from the amount formatter of the exact value. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanChart.swift`)
- Every spoken value of the radial plan audio graph is the formatter text of the exact amount. The Double is never spoken. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanChart.swift`)
- NativeRadialPlanGeometry holds renderer numbers only. A Double here never becomes a shown or spoken amount. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanGeometry.swift`)
- A shown ring amount comes from an exact decimal, never from the Double that places the ring. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanText.swift`)
- The ring step is 1, 2, 2.5, or 5 times a power of ten, and at least 1. Every ring amount is then a multiple of one half and exact. A plan too large for that has no ring amounts instead of an inexact one. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanText.swift`)
- The word "about" in the what-if headline already hedges the monthly amount, so that amount carries no approximate sign. (`Sources/VeyrandiUI/SubscriptionCharts/NativeSubscriptionCostPhrases.swift`)

### VeyrandiUI: Money input

- The shared input text has no grouping separators. The parser reads it in each locale. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetForm.swift`)
- The shared input text has no grouping separators. The parser reads it in each locale. (`Sources/VeyrandiUI/Goals/NativeGoalForm.swift`)
- An amount from the entry form is cleared, not relabelled, when the currency changes. The stored amount of an edited rule behaves the same until the person types an amount. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)

### VeyrandiUI: Money rounding

- The monthly amount of a row is a twelfth of the 12-month amount. It is quantized to the currency scale with half-even rounding, and it carries the approximate sign when quantization rounded it. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionPlanRows.swift`)

### VeyrandiUI: Planned payments

- The Undo banner of an Approve shows only for the command that the ledger now holds. The receipt refuses any other saved command, so no other change gets this banner. (`Sources/VeyrandiUI/ScheduledPayments/NativeOccurrenceSheet.swift`)
- One sheet owns its prepared command. A retry uses the same command, so the change applies once. (`Sources/VeyrandiUI/ScheduledPayments/NativeOccurrenceSubmission.swift`)
- NativeOccurrenceSubmission.clear takes back only a failed command. A saved outcome stays saved. An unknown outcome and a running save block, because the command can still apply. (`Sources/VeyrandiUI/ScheduledPayments/NativeOccurrenceSubmission.swift`)
- A conflict means that the store cannot apply the command: it was never kept, or its basis moved. (`Sources/VeyrandiUI/ScheduledPayments/NativeOccurrenceSubmission.swift`)

### VeyrandiUI: Planning drafts

- Relaunch resolves the original common review. The app never rebuilds a prepared command from raw text. (`Sources/VeyrandiUI/PlanningDashboard/NativePlanningDraftRestore.swift`)
- Raw input is recoverable provenance. Only the common reviewed-command boundary can authorize dispatch. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftSession.swift`)
- stored is the draft as the store last accepted it. draft can be ahead of it after a failed input write, and the store removes only the value that it holds. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftSession.swift`)
- Bindings publish complete raw edits synchronously. One writer then compares accepted revisions. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftSession.swift`)
- stage never dispatches. A failed pointer write leaves the exact common review recoverable. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftSession.swift`)
- When the review of a pointer is lost, the executor checks the receipt under the store lock. It cancels only a command with no financial outcome, and the draft can then go. (`Sources/VeyrandiUI/PlanningDrafts/NativePlanningDraftSession.swift`)

### VeyrandiUI: Repeating payments

- An edit that keeps the frequency keeps its day, so a new amount does not move the payments. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)
- A plan with one date keeps a schedule, and its one payment ends the rule. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)
- An edit keeps the time zone of the rule. The device zone applies to a new rule only. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)
- The rule stays editable on its account when that account is archived. A new rule takes an active account only. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)
- A plan looks ahead, so an earlier date of the record draft moves to today. Hidden amounts stay out of the fields. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)
- When an earlier command made the rule, a new rule closes the form. One more save would make a second, equal rule with a new identity. An edit stays open and names the state. (`Sources/VeyrandiUI/ScheduledPayments/NativeRepeatingPaymentForm.swift`)

### VeyrandiUI: Subscription costs

- A plan with a charge date that has no price shows no cost views, because a gap is not a zero. Hidden amounts hide every view and keep the section names. The what-if state belongs to the page and writes nothing. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionCostViews.swift`)
- A month report that cannot be calculated removes the share rows only. The plan does not depend on it. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionCostsPage.swift`)
- The share track fills only when the whole plan is complete, because an incomplete plan has no reliable share. Every track is then the dashed empty track. A hidden amount keeps the plain track. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionPlanRows.swift`)
- A subscription with price terms in another currency shows its original 12-month amount outside the plot and the total. The app invents no conversion. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionPlanRows.swift`)
- The geometry values are plot geometry only, and the texts come from the exact amounts. Each run ends with its last price term, and an uncovered day breaks the runs, so a price that does not apply is not drawn. (`Sources/VeyrandiUI/Subscriptions/NativeSubscriptionPriceHistory.swift`)
- A plan that costs nothing, or a plan with everything left out, is a valid zero. Its what-if bar is the track only. (`Sources/VeyrandiUI/SubscriptionCosts/NativeSubscriptionWhatIf.swift`)

### VeyrandiUI: Subscription terms

- The form holds the terms in effect on the day that Apply from starts with, the next charge. A later announced price stays a later price: datedChange keeps it, so it must not load into the form as the current price. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionFields.swift`)
- A charge today starts a paid period. Access therefore lasts until the day before the charge after today. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionLifecycleForm.swift`)

### VeyrandiUI: SwiftUI animation

- NativeRadialFractions is VectorArithmetic. A Shape that animates it gets every intermediate set of radii, so the area reshapes from the old to the new values. (`Sources/VeyrandiUI/SubscriptionCharts/NativeRadialPlanCanvas.swift`)

### VeyrandiUI: SwiftUI platform

- The confirmation dialog attaches to the button, because it does not present reliably on a list section. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetRemoveSection.swift`)
- The ViewBuilder is explicit here because Swift does not infer it when the View conformance is on the type declaration. (`Sources/VeyrandiUI/CashBudgets/NativeCashBudgetDetail.swift`)
- A sheet cannot share tile geometry with the screen under it, so the native zoom transition links the week strip and the month sheet. Reduce Motion keeps the default sheet transition. (`Sources/VeyrandiUI/Calendar/NativePlanningAgendaSection.swift`)

### VeyrandiUI: UI test fixtures

- The example book reads a fixed day, so the instant of the plan follows that day. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionForm.swift`)
- The example book reads a fixed day, so the instant of the action follows that day. (`Sources/VeyrandiUI/SubscriptionEditing/NativeSubscriptionLifecycleForm.swift`)

### VeyrandiUI: VoiceOver

- Every new notice text, also an equal one, changes token. VoiceOver then hears each post. (`Sources/VeyrandiUI/PlanningDrafts/NativeBudgetUndoNotice.swift`)

### VeyrandiUI: Surface layers

- The hosted content of NativeBudgetDetail gets a copy of the environment only in an update. It reads Increase Contrast and Reduce Transparency so that a change of either one causes an update and the veil follows the page. (`Sources/VeyrandiUI/Planning/NativeBudgetDetail.swift`)
- The page draws the light behind the viewport, so the viewport and its host have a clear background. (`Sources/VeyrandiUI/Planning/NativeBudgetDetail.swift`)
