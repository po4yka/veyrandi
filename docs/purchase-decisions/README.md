# Purchase decisions

Status: Implemented, with the exceptions that [calculation-rules.md](calculation-rules.md) names in the code status of each section. `Sources/VeyrandiApplication/Purchases` implements this family. It adds no new money concept: it reads the existing ledger, budgets, goals, plans, and pay basis.

## Product purpose

Purchase decisions help a user decide about a purchase before payment and learn from purchases after payment. A user can check a possible purchase, wait for a period, decide to buy or skip, and later answer "Worth it?". The user can also set commitments and run a no-spend challenge.

Every result is a derived fact with its basis. The family gives no score, verdict, or advice. A decision, a wait, a commitment, or a challenge never moves money, never blocks or makes a payment, and never changes an actual. It can only change what the app shows, reminds, and asks.

Rules for the whole family:

- A purchase check is a derived result. Only Wait, Skip, or Buy now writes a record. Skip or Buy now from a check that has no wait creates a purchase plan and a wait of zero days with that outcome.
- Buy now first shows the existing match candidates. It opens the filled Expense form only on "Add new", so it creates no duplicate actual.
- The check offers Buy now, Wait, and Skip with equal weight. No action is the default.
- A not-spent amount is an estimate. It is not income, savings, or funding. Only a confirmed transfer or funding allocation changes a goal.
- A match candidate is never proof. The user confirms each link.
- A missing input makes a line unavailable with its reason. It is never 0.
- UI copy is neutral. Use "Worth it?" and "Not spent". Do not shame the user.
- Platform routes (Shortcuts, Siri, Wallet) are optional and have their own gates.

Out of scope: badges, achievements, levels, social sharing, blocking payments, bank card controls, price tracking from shops, and a Safari checkout extension.

See the [calculation rules](calculation-rules.md) and the [screen contract](screen.md).

## Feature ownership

| Feature | Outcome |
| --- | --- |
| [F-260](../features/purchase-decisions/f-260-purchase-check.md) | Show what a possible purchase does to the user's budget, allowance, goals, and recent spending before payment |
| [F-261](../features/purchase-decisions/f-261-waiting-period-reflection.md) | Put a possible purchase on a price-based wait, with reasons and a desire rating at start and at end |
| [F-262](../features/purchase-decisions/f-262-decision-outcomes.md) | Record bought, skipped, or still waiting; link the actual; keep not-spent amounts as estimates |
| [F-263](../features/purchase-decisions/f-263-purchase-review-return-windows.md) | Ask "Worth it?" after a purchase and remind the user before a return window closes |
| [F-264](../features/purchase-decisions/f-264-purchase-patterns.md) | Show when and where purchases happen and which ones the user marked not worth it |
| [F-265](../features/purchase-decisions/f-265-spending-commitments.md) | Let the user set rules that become stricter at once and less strict only after a delay |
| [F-266](../features/purchase-decisions/f-266-no-spend-challenges.md) | Track a no-spend or capped period from actuals, not from check-ins |
| [F-267](../features/purchase-decisions/f-267-purchase-check-shortcuts.md) | Run the purchase check as an App Intent and from an "App is opened" automation |
| [F-268](../features/purchase-decisions/f-268-payment-tap-feedback.md) | After a Wallet tap, show the draft's effect on the envelope and allowance, marked "Not confirmed" |
| [F-269](../features/purchase-decisions/f-269-financing-cost-check.md) | Show the total paid, extra cost, and future payments of an installment or pay-later choice |

## Journeys

The [journey registry](../journeys/README.md) contains J-170–J-178:

- [J-170](../journeys/purchase-decisions/j-170-check-and-wait.md): share a product link, run the check, and start a 7-day wait.
- [J-171](../journeys/purchase-decisions/j-171-skip-and-move-to-goal.md): finish a wait, rate desire again, skip, and move the amount to a goal.
- [J-172](../journeys/purchase-decisions/j-172-buy-and-match.md): finish a wait, buy, and confirm the matched actual with variance.
- [J-173](../journeys/purchase-decisions/j-173-review-and-refund.md): answer a purchase review and record a refund inside the return window.
- [J-174](../journeys/purchase-decisions/j-174-patterns-and-commitment.md): inspect purchase patterns, add a commitment, and cancel a pending loosening.
- [J-175](../journeys/purchase-decisions/j-175-no-spend-month.md): run a no-spend month in which a correction changes the status.
- [J-176](../journeys/purchase-decisions/j-176-check-from-automation.md): check a purchase from an "App is opened" automation.
- [J-177](../journeys/purchase-decisions/j-177-declined-tap-feedback.md): get tap feedback for a payment that is later declined.
- [J-178](../journeys/purchase-decisions/j-178-pay-now-or-installments.md): compare paying now with four installments.

## Reuse existing financial contracts

The family reuses these owners. It does not copy their records or formulas.

| Need | Existing owner | Use in this family |
| --- | --- | --- |
| Wishlist item | [F-059](../features/planning/f-059-wishlists-warranties.md); a wishlist is a `PlannedSpending` of the purchase kind | A wait is added to the plan. There is no new wishlist entity. |
| Daily allowance after commitments | [F-034](../features/planning/f-034-forecast-daily-allowance.md) | The check reads it. No new formula. |
| Budget threshold | [F-035](../features/planning/f-035-budget-threshold-alerts.md) | The check and commitments reuse the actual and forecast threshold logic. |
| Work hours, goal time, annual cost | [F-144](../features/insights/f-144-purchase-wage-equivalents.md), [F-145](../features/insights/f-145-savings-time-equivalents.md), [F-146](../features/insights/f-146-cumulative-cost-scenarios.md) | The check shows these results. No new formula. |
| Avoided cost as an estimate | [F-058](../features/planning/f-058-habit-weekend-savings.md), [data model](../data-model.md) habits row, [domain model](../domain-model.md) life tools | F-058 keeps habits. This family owns "Not spent" for single purchases. A confirmed transfer is required to count toward a goal. |
| Plan to actual link and variance | [F-207](../features/planned-spending/f-207-plan-actuals.md), match candidates in [F-022](../features/records/f-022-capture-review-and-reconciliation.md) | Reuse `PlanActualLink` and `MatchDecision`. |
| Goal contribution | [F-040](../features/planning/f-040-savings-goals.md), [F-204](../features/planned-spending/f-204-plan-funding.md) | "Move to goal" opens the existing transfer or funding command with a `FundingAllocation`. |
| Refund | Refund rules in the [domain model](../domain-model.md), `RefundLink` | The review links to the existing refund path. |
| Reminders | [F-066](../features/experience/f-066-reminder-controls.md), `ReminderTopic` | Add three topics: wait ended, purchase review, and return window. |
| Share sheet and Apple Pay drafts | [F-018](../features/records/f-018-share-sheet-capture.md), [F-019](../features/records/f-019-apple-pay-capture.md) | Add a route to the check. Drafts stay drafts. |
| Context recipes and action snippets | [F-234](../features/automation/f-234-context-recipes.md), [F-221](../features/automation/f-221-query-actions.md), [F-232](../features/automation/f-232-action-review.md) | Add the "App is opened" recipe and the check action. |
| Installments | [F-038](../features/planning/f-038-installment-plans.md) | The financing check uses its payment schedule. |
| AI explanations | [F-163](../features/ai/f-163-analysis-insights-suggestions.md) | Patterns are reviewed candidates. The local calculation needs no AI. |
| Day state names | [F-058](../features/planning/f-058-habit-weekend-savings.md) | Challenges reuse only the state names avoided, consumed, unknown, and upcoming. Each day state comes from actuals, not from check-ins. |
| Classification rules | [F-011](../features/records/f-011-classification-rules.md) | Commitments are separate from classification rules and from protected reserves. |

## Accepted model and implementation gates

The [domain model](../domain-model.md), [logical data model](../data-model.md), and [product decisions](../product-decisions.md) define actuals, refunds, funding, plans, and habit estimates. Specify one bounded journey in a spec of `docs/specs/` with the code. These gates apply:

- No payment is blocked or made. A wait, a commitment, or a challenge changes only what the app shows, reminds, and asks. Buy now first shows match candidates and opens the filled Expense form only on "Add new"; the user saves it.
- Selected defaults: wait tiers below 25 none, 25 to below 100 one day, 100 to below 500 seven days, 500 and above thirty days; review on day 14; review minimum 50; return reminder 2 days before; commitment loosening delay fixed at 48 hours for every commitment, with no user choice; commitment kinds: a wait at or above an amount and a weekly or monthly cap for a category (a no-spend period is a challenge with allowance 0); pattern minimum 5 answers; no gamification. A skip without a wait counts as a not-spent estimate.
- App Intent (F-267): the intent takes item, price, currency, and category; it asks for a missing price or category and never assumes one. Delivered: the intent opens the check in the app and answers with the check preview in words; the decisions stay in the check sheet. Deferred until the runtime evidence below exists: a snippet with its own buttons outside the app. The snippet is read-only and offers Buy now, Wait, and Skip with equal weight. A write needs an explicit confirmation; Wait starts a wait only after the user confirms. Rendering a snippet again writes nothing. Snippet modes, the confirmation surface, and the "App is opened" trigger need runtime evidence on each supported iOS version. The app cannot create or turn on a personal automation. See [platform eligibility](../automation/platform-capabilities.md).
- Wallet tap (F-268): the Transaction trigger reacts to a selected card tap. It has no documented field or status schema and no universal coverage. It can time out, repeat, or fire for a declined payment. Feedback uses the draft and says "Not confirmed"; totals use confirmed actuals only.
- Notifications are local only, scheduled on the device under F-066. Lock-screen text is generic by default, such as "A purchase decision is ready". Amounts show only with permission and never when amount hiding is on.
- No automatic merchant lookup, price tracking, new dependency, bank connection, or platform target is selected. This catalog contains no implementation or runtime acceptance claim.
