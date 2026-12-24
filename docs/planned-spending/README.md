# Planned purchases and expenses

Status: in the app. This family defines the Plans screen (`Sources/VeyrandiUI/Plans`)
and complete paths from intention to reviewed funding and actual spending.

## Product purpose

A purchase plan describes an item the user wants, such as a phone or robot
vacuum. An expense plan describes a future cost or event, such as relocation
or vacation tickets. Both share estimates, priorities, funding, dates, and
actual-payment links. An expense can have several components and payment stages;
a purchase can compare several variants. Neither type is a ledger transaction.

The dedicated screen provides All, Purchases, and Expenses views. It answers:
what is planned, how much cash is needed, what is assigned, when payment is
expected, and what needs attention next. A detail view supports estimates,
milestones, funding, scenarios, comparisons, and actuals. See the
[screen contract](screen.md) and [calculation rules](calculation-rules.md).

## Feature ownership

| Feature | Outcome |
| --- | --- |
| [F-200](../features/planned-spending/f-200-plans-screen.md) | Separate screen, views, search, filters, scoped summaries, and empty/error states |
| [F-201](../features/planned-spending/f-201-purchase-details.md) | Item details, quantity, characteristics, variants, target date, and draft reuse |
| [F-202](../features/planned-spending/f-202-event-expenses.md) | Events, components, commitments, payment stages, and refundable deposits |
| [F-203](../features/planned-spending/f-203-cost-estimates.md) | Price breakdown, ranges, source dates, fees, contingency, and revisions |
| [F-204](../features/planned-spending/f-204-plan-funding.md) | Goal/category links, shared allocation identity, partial funding, and contribution plans |
| [F-205](../features/planned-spending/f-205-plan-scenarios.md) | Timing, variant, priority, cash-flow, and funding scenarios |
| [F-206](../features/planned-spending/f-206-plan-lifecycle.md) | Pause, cancel, reopen, archive, commitments, fulfillment, and reminders |
| [F-207](../features/planned-spending/f-207-plan-actuals.md) | Actual links, partial payments, variance, refunds, and reconciliation |
| [F-208](../features/planned-spending/f-208-plan-comparison.md) | Aligned options, running costs, earnings equivalents, and optional AI explanation |

The [journey registry](../journeys/README.md) contains J-120–J-128. Examples cover
a purchase, relocation deposit, vacation payment stages, changed quote,
competing funding, postponement, cancellation, and a purchase return.

## Reuse existing financial contracts

F-059 retains item intentions and warranty evidence; the new purchase path adds
dedicated planning controls. F-040 owns savings contributions. F-100–F-102 own
cash assignments and targets. F-004/F-038/F-039 own planned records, installments,
and upcoming events. F-052 owns the trip view. Their links identify the same
obligation, allocation, or payment rather than copying amounts into new balances.

F-144–F-147 own work/salary/saving equivalents. F-160–F-167 own optional AI
explanation of permission-checked evidence. Manual creation, comparison, and
funding remain usable without AI. Common privacy, sharing, persistence, export,
and accessibility contracts apply to plans and their evidence.

## Accepted model and implementation gates

The [domain model](../domain-model.md), [logical data model](../data-model.md)
and [product decisions](../product-decisions.md) define estimates, completion,
surviving obligations, deposits, shared funding, dates and currency rules.
Specify one bounded journey in a spec of `docs/specs/` with the code. Navigation placement,
accessible presentation, reminder delivery and external-source eligibility need
the selected slice's observable acceptance. No automatic merchant lookup,
price scraping, booking, order, payment, new dependency, or platform target is
selected. This catalog contains no implementation or runtime acceptance claim.
