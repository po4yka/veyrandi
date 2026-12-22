# Accounting, obligations, forecasts and funding

This stage implements deterministic Core workflows over explicit immutable reads.
An application adapter must persist accepted batches, enforce access and capture
one current read. The workflows do not execute payments or supply financial UI.

## Accounting

An account unit has one retained non-trashed opening. Its financial balance is:

`B(unit, day) = opening + sum(effective signed movements from anchor through day)`.

A query before the opening is unknown. A missing or trashed opening is unavailable.
Archive keeps effects; trash excludes them. A future accepted actual enters only
when the cutoff reaches its financial day. Deficit is `max(0, -B)`.

Commands operate on a complete validated ledger value. A successful batch returns
its new value, outcome and revision state together. Failure leaves the input value
unchanged. Expected revisions prevent stale replacement. The operation identity
is bound to its typed payload; identical retry returns the retained result without
another effect. A correction replaces the original aggregate once. Transfer
principal and fees remain one aggregate during trash and restore. Recovery ends
exactly 30 elapsed UTC days after removal. Account type is stable once a unit
has an opening or historical movement, including recoverable removed history.
Name and explicit inclusion policy remain editable. Matched rules must share one
space before ranking; removed rules cannot win. One interest component has one
economic direction; incoming and outgoing interest need separate components.

Period activity uses the selected financial, event, booking or value date. Missing
alternate dates are disclosed, without fallback. It reduces components once:
expense, fee and interest consumption minus refunds. Transfer, debt and investment
principal retain their own purposes. Financial openings are not bank-date anchors.

An event that lacks the selected date makes the activity incomplete for every period, because the missing date could place it inside the period. The input manifest lists every event, including trashed ones, so a trash or restore changes it. Each entry records the selected-basis date, named after the basis such as `bankBookingDate`, or a missing marker when the event has no such date.

## Obligation calendar

Generate nominal slots from an explicit stable anchor, rather than adding months
to an already clamped day. The caller passes the anchor with every terms record
and keeps it unchanged across terms revisions, so the phase survives a terms
change. The anchor is on or before the start of each effective range, so it never
hides a slot. January 31 therefore becomes February's last day and March 31. The
selected skip policy omits the invalid month day. Weekly schedules use ISO
weekdays, Monday 1 through Sunday 7. Effective terms cannot overlap. Pauses skip
slots and preserve phase. Archived rules and terms keep their calendar effect;
trashed rules and terms generate no slots. A bounded request fails if its limit is
exceeded; it cannot silently return a complete-looking truncated calendar.

Date-only schedules retain no invented instant. Timed schedules use their stored
zone. A repeated local time selects the earlier instant; a missing local time moves
to the first valid instant. The local day is a proleptic Gregorian day, with no
1582 cutover, and the zone offset may include seconds, as in historical local mean
time. Results disclose clock adjustment. Device travel does
not rewrite the schedule zone or financial day.

Preparation retains nominal occurrence identity across overrides and term changes.
The step `every` of a schedule is at most the span of the representable years,
counted in its own unit: 3,652,059 days, 521,723 weeks, 119,988 months or 9,999
years. A larger step never yields a second slot, so schedule creation rejects it.
A slot override either skips the slot or changes its due date or amount; an
override that skips and also sets a due date or an amount is invalid. An override
belongs to the nominal slot of its rule: the terms record in its key is provenance
only, so an override follows its slot when another terms record generates it
today. An override for a nominal slot that no effective terms generate is invalid,
and two overrides for one nominal slot are a duplicate. An already processed
economic slot is reused. A trashed occurrence records nothing, and preparation of
a slot whose only record is trashed fails closed: restore or permanently remove
the record first. An archived occurrence still records its slot. A processed
occurrence whose nominal slot lies in the window but is no longer generated, for
example after a retroactive day change, stays in the result as an existing slot
with its recorded key and a due date equal to the slot. Pending and failed
occurrences of such a slot are dropped. Retained slots count toward the slot
limit. Default preparation creates an obligation and review draft. Neither a due
date nor a posting-policy label proves current payment authority. The caller
passes the existing occurrences of the rule explicitly. The request metadata
belongs to the new obligation and draft and must be at the initial revision. When
the slot already has an occurrence, the caller also passes the revision it read as
`expectedOccurrenceRevision`; a different value fails with a conflict, as does a
request time earlier than the occurrence's last update. The prepared occurrence
advances that revision by one.

`remaining = due - effective paid coverage - waived - cancelled`.

Both obligation-side and actual-side coverage must fit the accepted basis.
Coverage without financial effect is ignored in every check, including the check
that its actual component exists. Components are checked in identifier order, so
the same invalid input always gives the same error. The common ledger read
validates all effective claims. `status` then counts only coverage whose actual
date, passed in `actuals`, is on or before the cutoff; effective coverage without
a date fails with a missing reference. A future payment cannot close a current
obligation, but its claims must still fit both global limits today. Dispute is
separate from settlement: it may cover any part of the standing claim (due less
waived and cancelled), paid or open, and it never changes the remainder. Due today
is not overdue; a positive remainder before today is overdue. Calendar totals
separate payable and receivable denominations.

## Forecast run

The current balance is the starting basis. The basis is the net position: it
sums the opening balance of every unit with financial effect per currency, so a
credit unit lowers it and an investment unit raises it. The forecast read holds
the account of every unit. It uses the account types only for the coverage
direction rule. A liquid-cash forecast is not defined. A run merges
accepted future actuals,
remaining obligations and unmaterialized assumptions. Explicit source links replace
an assumption by its obligation and covered obligation portions by actuals. A due
900 obligation covered by actual 300 contributes actual 300 plus remaining 600,
not 1,800. An unlinked equal amount is not proof of the same economic payment.
A dispute does not change any forecast flow; the run checks its currency and
sign but not its size against the remaining amount, which the obligation
calendar validates for the current date.

Sort by financial day and stable source identity, sum each day, then emit end-of-day
balances. This makes input order irrelevant and avoids an invented intraday order.
Retain native currency paths; aggregate only with explicit reporting exchange rates.
A forecast read rejects market observations after its cutoff.
Apply a dated future opening at the start of its financial day. Earlier movements
on that unit do not change its balance. Each end-of-day point carries coverage.
A point before the opening has an unknown balance for that unit. From the
opening day, the point includes its opening amount and effective movements.
Keep conversion exact until a stated presentation boundary. Unknown openings,
dates and rates remain missing coverage. Each path has explicit coverage; unavailable
paths do not assert that their retained partial number is a known balance. Coverage whose actual lies outside the
run horizon must not hide an expected payment without an explicit gap.
A native currency path reports a replacement gap in the currency of the replaced
assumption, and a covered-outside-horizon gap in the obligation and covered
actual currencies. An assumption without an amount marks every path.

Scenario assumptions and overrides affect only their run. They never post actuals,
change obligations or make expected income available for today's funding.

## Funding

Eligible received backing uses active cash, bank and savings balances. A deposit
needs explicit liquid inclusion. Credit and investment accounts cannot supply
backing. Net signed eligible balances before clamping:

`net = sum(eligible signed balances)`;
`available = max(0, net)`; `deficit = max(0, -net)`.

All effective uses, including future consumption, must fit the original assignment
before the current projection is calculated.
Outstanding assignment is original assigned money minus effective consumed,
released and reassigned uses. Count each allocation once even when a goal and plan
share its target. Account and pooled allocations draw on the same backing. A fall
in backing exposes shortage instead of creating credit. Missing balances or rates
block proposals that depend on them. A zero balance needs no rate, and a
forecast currency with a zero start and no flows adds no conversion gap. An
allocation with no outstanding money reserves no backing and adds no gap.
Outstanding money on an archived or otherwise ineligible source unit reports an
`ineligibleSource` gap, and a missing balance is reported only for an eligible
unit. Original assigned denomination stays fixed;
an FX estimate changes target coverage only. The run rounds each display
independently to the reporting minor unit: available and unassigned round down,
assigned and deficit round half-even, and shortage rounds up. A display can
differ from exact arithmetic by less than one minor unit, so available, assigned
and unassigned need not add up; `netCash`, `exactShortage` and the proposal and
acceptance checks use exact values, and a rounded-down display never shows more
money than a proposal can assign.
Funding and forecast conversions use the dated direct-or-inverse rate selection.
An inverse-only rate converts, and a direct quote wins over an inverted quote of
the same date even when the two are not reciprocal. A funding or forecast read
holds at most one rate for each ordered currency pair and rejects a second one
(`duplicateIdentity`). In a calculation context, such as goal progress, two
same-day quotes of one orientation that disagree fail with `conflict`.
A funding read rejects an effective allocation under a trashed
target and an effective use of a trashed allocation (`invalidState`); the
adapter trashes the whole group through reviewed redistribution. An allocation
period scopes budget cash funding to one budget period. The funding run reserves
backing for every effective allocation, whatever its period, so current and
future period allocations all reduce the unassigned pool.

Proposals apply priority, explicit order and stable identity. Higher priority
comes first, then lower explicit order, then identity; a minimum reserve does
not change the order. Top-up requests the
positive target gap; fixed contribution retains its stated amount. A fixed or
recurring policy suggests nothing once the known need is zero; without a target
amount the need is unknown and the stated amounts stay. Amount-by-date
uses the actual remaining contribution slots and distributes residual minor units
so that suggestions equal the gap. Recurring contributions require resolved slots
and amounts. Minimum and protected reserves stay explicit. A protected-reserve
target makes every proposed assignment protected, and acceptance rejects a new
unprotected allocation to it. A proposal in a currency other than the target
currency keeps a target estimate only when a direct rate exists; without one the
assignment has no estimate. A protected release or
reassignment needs confirmation. Proposals are read-only until separately accepted. Core acceptance validates the
complete replacement, exact shortages, source capacities and protected release
before returning one new read generation. A valid release can reduce an existing
shortage without requiring all shortage to disappear. A proposal suggests no
money while a shortage exists, because acceptance rejects a new allocation then.
While a shortage exists, acceptance allows only a release or use that does not
worsen the shortage or any source capacity. It rejects a new allocation and a
reassignment, because a reassignment adds a destination allocation. Acceptance
rejects a candidate with a new funding gap as incomplete backing
(`invalidState`), and only a real shortage as `outOfRange`. A new allocation,
and the destination of a reassignment, must use an existing active target. The
minimum reserve check values outstanding allocations at the read rates; a
retained estimate rate is evidence for target coverage only.

Daily allowance divides nonnegative remaining capacity by remaining financial days,
including today. A negative capacity has a separate deficit. Zero remaining days
makes allowance unavailable. Exact rational division preserves repeating results.
A trip applies this rule to its budget less the records before today, and then
subtracts the records of today (`NativeTripDay`). A purchase check and the Wallet
reply apply it to all that is left of a budget.

## Common read and linked records

`FinancialEngineRead` binds a validated `LedgerBook` to the common calculation read
and derives forecast and funding balances from that ledger. `validatePlanning`
checks paid links against current actual identities, lifecycle, direction and caps.
It returns calendar and funding evidence together. After correction, trash or
restore, the adapter must validate its reviewed related-record replacements before
committing the complete read. Active coverage cannot survive a trashed actual.
Every movement of a covering component must have the direction of the obligation: an outflow
covers a payable and an inflow covers a receivable. A balanced `debtPrincipal` or `transferPrincipal`
component, whose movements net to zero in every currency, is judged on its movements outside credit
accounts, because the credit account is its counter side. A card repayment (cash out, card in) can
cover a payable, and a receipt that reduces a credit-account position (cash in, card out) can cover a
receivable. A component with movements of both signs and no credit account, such as an own-account
transfer, cannot back paid coverage. A retained deposit moves zero, so it cannot back paid coverage.
The forecast run gets its direction verdict from the same helper, so one coverage link has the same
direction verdict in both. A direct `ForecastRead` rejects a unit whose account is not in the read
and a component that is in two events.
`validatePlanning` validates coverage once per read, not once per obligation.
Legitimate negative balances expose shortage without prohibiting accounting edits.

The ledger is the single authority for what it owns. `fundingRead` replaces the supplied
accounts, units, events and balances with the ledger values and keeps the supplied targets,
allocations, uses, rates and reassignments. `forecastRead` replaces the supplied accounts,
units, events and starting balances and keeps the supplied obligations, coverage, settlements,
assumptions and rates. A supplied value for a replaced collection is ignored, not rejected.

Store generation includes all relevant ledger and planning mutations. A trusted
adapter must stamp the ledger read with that common generation and recheck current
store, principal and access identity before acceptance. These values are read
assertions; they do not supply authorization or storage isolation.

## Evidence boundary

See the change `implement-financial-engines` for tests and observed gates.
Host tests prove public deterministic rules. Simulator UI, e2e and image tests
continue to validate the existing shell. These checks do not prove persistence,
crash recovery, cloud encryption, shared access or live provider behavior.

## Public API map

| Boundary | Entry point |
| --- | --- |
| Validated accounting read | `LedgerBook` with `LedgerCatalog` and `LedgerExecutionState` |
| Atomic value command | `LedgerBook.applying` and `LedgerCommand` |
| Accounting queries | `balance`, `balances`, `activity`, `reconcile`, `reconciliationAdjustment` |
| Schedule and review preparation | `ObligationCalendar.expand`, `prepare`, `status`, `summarize` |
| Forecast | `ForecastRead`, `ForecastRecords`, `ForecastRun.evaluate` |
| Funding | `FundingRead`, `FundingRecords`, `FundingEngine.evaluate`, `propose`, `accept`, `contributions` |
| Daily capacity | `DailyAllowance.evaluate` |
| Common ledger capture | `FinancialEngineRead.fundingRead`, `forecastRead`, `validatePlanning` |

Calendar expansion defaults to 10,000 generated slots; a caller can select a
limit up to the hard ceiling of 100,000. Contribution
inputs have a ceiling of 4,096 slots. Forecast windows have a ceiling of 36,600
elapsed days. These are checked computation limits, not product amount limits.
A request above a ceiling fails explicitly rather than truncating a complete result.

## Remaining financial families

The [complete financial calculation runtime](remaining-financial-calculations.md)
builds budgets, plans, subscriptions, goals, cards, capital, analytics, reports
and life tools on these foundations. A balanced card principal component contains
liquid cash out and credit account in. A foreign principal payment uses separate
native parts with accepted conversion evidence. It is not another expense.

Funding actual consumption retains exact native sums, one optional aggregate
posting quantization and its rounding residual in `FundingRun.actualCoverage`.
The aggregate posting cap applies once per component. Multiple small uses cannot
each round to zero before that cap. Reporting FX observations must be dated on or
before the funding cutoff. Accepted conversion is retained separately from the
rate used to show a reserve in the reporting currency.
