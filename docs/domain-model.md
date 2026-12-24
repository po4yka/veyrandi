# Domain model

Status: Accepted design baseline, 2026-10-03. The [Core implementation](business-models.md)
provides business records and pure local checks. This document does not establish
financial UI, storage, command execution or external service acceptance.
The full [feature catalog](features/README.md) is the target scope. Delivery uses bounded slices, not one implementation per feature.

[Product decisions](product-decisions.md) records the owner's answers. Rules
marked **Design default** below are the selected answers to questions delegated
to the implementation team. Change a default through a reviewed specification.
[Data model](data-model.md) defines logical persistence and integrity.

## Business terms

| Term | Meaning |
| --- | --- |
| Space | A private or shared financial book with one ownership boundary. |
| Account | A named place that holds or owes money. One account can hold several currencies. |
| Account unit | One currency balance inside an account. |
| Opening | An accepted balance at the start of a financial day for an account unit. |
| Actual event | An accepted record of financial activity, including future-dated activity. |
| Movement | The signed money effect of an actual event on an account unit. |
| Component | A part of an event with its own purpose, such as expense, transfer principal, or fee. |
| Classification | An assignment of a component to a category or reporting label. |
| Evidence | An observation or document that explains a candidate or an accepted record. |
| Obligation | An amount owed or expected to be received under stated terms. A due date does not prove payment. |
| Coverage | The part of an obligation satisfied by a linked accepted payment or other explicit settlement. |
| Funding | An assignment of received eligible money to a purpose. It does not move money. |
| Goal | A desired funding amount or outcome. |
| Plan | An intention with estimates, stages, funding, and links to actual activity. |
| Refund | A separate accepted receipt or reversal linked to a purchase when known. |
| Valuation | A dated estimate of an asset or liability, not money received. |
| Snapshot | A result and its stated inputs at a known calculation basis. |
| Trash | Recoverable removal from active financial calculations for 30 days. |

## Five data kinds and ownership

Keep actual events, evidence, obligations, plans/funding, and derived results
separate. Only an accepted financial command changes an account balance. A quote,
due occurrence, model answer, or funding assignment cannot do this by itself.

Every financial aggregate belongs to one space. Local use needs no app account.
References must stay inside that space unless the explicit bilateral transfer contract below
permits disclosure. Switching a screen does not change a draft's destination.
Business identities remain separate from provider identities and file row IDs.

The application reporting currency is one setting for the person, across spaces.
Records retain original currencies. A changed display currency recalculates
reports; it cannot rewrite accepted movements. Missing conversion rates make a
combined total incomplete. Never substitute a rate of one between currencies.

## Exact values

Owner policy: fiat money first; a movement is nonzero, except the neutral movement of a retained deposit; a zero opening is valid.
There is no product amount ceiling. The numeric representation is finite and
checked: input, multiplication, aggregation, and conversion must detect overflow
or loss of required precision and leave the accepted state unchanged.

**Design default:** use exact base-ten decimal values in the domain. Store a
canonical decimal coefficient and scale, never binary floating point. Fiat entry
uses the currency's published minor-unit precision. A higher-precision input
requires an explicit rounding preview before acceptance. Asset quantities and
rates have independent precision; do not reuse fiat precision for units.

Use round-half-to-even for conversion and calculated fiat totals. Preserve the
unrounded basis when needed for explanation. For proportional shares, calculate
exact proportions, allocate whole minor units, then distribute residual units
by largest fractional remainder; break ties by stable recipient ID. Negative
values use the same absolute allocation followed by the original sign. The
allocated parts must equal the accepted whole. Store a manual adjustment as an
explicit part, not a hidden rounding correction.

`MoneyAllocator` is the rule for proportional shares of one accepted whole. Refunds of a split purchase use it (`NativeRefundPurchaseAllocation`, `NativeRefundResplit`). A flow that splits one accepted amount by weight must use it, and a flow with its own rule must state that rule. Scheduled-slot suggestions in [financial engines](financial-engines.md) are a different case on purpose: they distribute residual minor units across the remaining contribution slots so that the suggestions equal the gap, and they do not rank slots by fractional remainder.

Entry uses a positive magnitude and explicit event purpose. Movements use signed
values: receipt is positive, payment is negative. Refund, opening, transfer,
interest, fee, and reconciliation are distinct purposes. Zero-net transfers can
have nonzero movements; a zero opening is a basis, not a zero movement.

## Dates and balances

Store financial date, optional event instant and captured time-zone identifier,
source local date/time, booking date, value date, and recording instant separately
when supplied. The financial date is required for an actual event. Default the
event time zone from the device at entry; later travel does not change old dates.
A captured event with an instant must agree with it: the instant's local date in
the captured zone equals the captured date, and its hour, minute and second equal
the captured time when one is present (fractions of a second are not compared).
A mismatch fails as `invalidValue("captured event time")`. Without an instant, the
local date and time are kept as entered. The defaults for the current time, the
device zone and a new identity (`RecordMetadata`, `DateRoles`, `EntityID`) capture
entry-time facts only. Engines and application code pass an explicit instant and
identity and must not rely on those defaults.
Reports default to financial date and may select another named date basis.
A missing bank date stays missing. Gregorian date-only values form the internal
basis; locale/calendar choices affect input and display, not stored identity.

A future-dated actual is accepted immediately but is outside today's as-of
balance. Upcoming views distinguish it from an unpaid intention. A projection
includes its movement once and excludes paid coverage from the corresponding
future obligation. It must not infer that its money is available today.

Each account unit has one active opening anchor at the start of its financial
day. For cutoff day D on or after anchor A:

`balance(D) = opening(A) + active movements with A <= financialDate <= D`.

Pre-anchor actual events remain available for history and period reports but
are not added again to the opening. Pre-anchor balance queries report an unknown
basis; they do not claim a reconciled historical balance. A backward estimate
requires explicit complete-history coverage and an inferred label. Editing an
opening amount or day is allowed, previews affected balances, and replaces the
basis exactly once. A reconciliation adjustment is a new event, not an automatic
opening edit. A reconciliation compares a statement with the financial-date balance and keeps the ledger generation it read; an adjustment proposal is refused as a conflict once the book generation has changed. Confirmation saves the cutoff, currency, statement amount, ledger amount, and captured generation.
When the balances differ, the same command saves the adjustment and its reference.
The account keeps this comparison when later activity changes its balance.
Future openings do not establish today's balance.

History is the period before the opening anchor of an account unit. An event dated before the anchor counts in period reports and analytics and changes no balance on any date: a balance before the anchor stays unknown, and a balance on or after the anchor starts at the opening. A history import uses this boundary: it adds only events before the opening of their account, so the balance that the person saved stays exact. An event on or after the opening is current activity and goes through normal entry with its duplicate check.

Negative balances are permitted for every account unit. Show the signed value,
deficit, and funding shortage. Default funding eligibility includes active cash,
bank, and savings units; deposit units need an explicit liquidity setting.
Credit, investment value, promised income, and expected refunds do not create
eligible received funds. For the default funding pool, sum included signed
balances under disclosed conversion bases, then clamp available funding at zero.
Thus a +100 unit and a -30 unit contribute 70, not 100. Missing balances or rates
make eligibility incomplete and block assignments that depend on the missing part.

## Actuals, edits, and classification

An event owns movements and components. A 120 expense with category parts 80 and
40 moves 120 once. A 60 payment containing expense 50 and cash withdrawal 10 has
expense and transfer components, with their own movements and eligible report
bases. A transfer groups both principal sides and any fees. Same-currency
principal balances to zero; cross-currency principal retains both accepted
amounts and conversion basis. Fees have separate expense components.

An event can hold an origin. No origin means that the person entered the event. An origin names the agent grant that added the event; for a history import it also holds the import, the source kind (statement, message, receipt, or other) and label, a short quote, and the fields that the agent inferred instead of read (category, counterparty, kind, or date). The origin of the first save stays when the event changes. When the person changes an inferred field, that field leaves the inferred set; a change by an agent keeps the set.

Transfer and debt principal movements net per account unit before the amount check, so offsetting movements on one unit are not a second side. A cross-currency transfer principal has exactly two currencies: every unit of one nets negative, every unit of the other nets positive, and each side equals the component amount converted with the accepted basis; any other shape fails as `invalidValue("cross-currency transfer sides")`. Other purposes, such as asset principal and reconciliation, check only the net total of their movements.

Category is optional. **Design default:** categories have an acyclic hierarchy
with no product depth cap. Income/expense applicability is explicit and the
ledger enforces it: an expense category applies to expense, fee, refund, and
outgoing interest components; an income category applies to income and incoming
interest components; a both category applies to either side. Transfer principal
and other principal purposes take no category. Renaming
or moving retains identity; reports use current labels and saved snapshots
retain their displayed basis. Archive used categories; deletion requires
reclassification or retained historical identity. The category array in the space catalog is the
accepted display order. Creation appends; correction and archive retain position.
An archived category is not offered for new records: a template or a rule keeps an
archived category that it already names, and a save that newly chooses one is refused.
An explicit reorder includes every current category exactly once and advances
all category revisions atomically. Settings and entry use that same order.
Tags are many-to-many.
Counterparties use one identity with merchant, recipient, or person roles;
confirmed aliases merge only after review. Ordered classification rules use an explicit rank where the lowest rank wins, and only active rules apply;
an archived rule is disabled. Budget rules use a `rank` in the same direction. Only the funding `priority`
orders the other way: the highest priority is served first. Equal-rank actions merge field by field: tags are united, exclusion is on when any action is on, and
categories and account units must agree or be absent. An account action names one
scoped account unit, including its currency. When a person accepts a different
currency in a new draft, raw money and conversion inputs are cleared for fresh
input; no conversion is inferred. Contradictory categories or account units require review, and the merge gives the same
result for every input order. Suggestions remain
separate from deterministic rules; no rule silently changes accepted history.
An event flagged as excluded from reports adds no report row and no report gap.
Gross activity, balances, deficits and reconciliation still include it. Gross
activity also identifies a missing booking date for such an event. Explicit exclusion wins over every other report selection. An event accepted from a reviewed draft is excluded when the draft review or the matched rule action sets the exclusion (`DraftReviewDetails.annotations(applying:)`); neither source can switch the other off.
An event names at most one place through `LedgerEventAnnotations.place`, a reference in the space of the event. The place is a saved entry of the ledger catalog: a name, an optional map position and an optional address. A report grouped by place gives one group for each referenced place and one for rows without a place, with the same expense, refund, and net spending rules as the totals; two places with one name are two groups.

All editable fields, date roles, components, evidence links, and classifications
support reviewed correction. Expected versions prevent stale replacement.
Detailed before/after audit history is optional; revision, operation identity,
payload binding, and conflict detection are always required. A duplicate creates
a fresh draft and receives fresh event and command IDs only on acceptance.

Manual batches are atomic. **Design default:** supported bulk changes include
category, tags, counterparty, note, exclusions, date, context, destination where
all selected references remain valid, and trash/restore. Preview exact fields
and affected count. Import can explicitly select valid rows and omit invalid or
duplicate candidates; that reviewed selection commits atomically. Very large
imports may use disclosed atomic chunks with durable accepted/failed counts.
Do not report an unreviewed partial result as success.

Trash removes effects immediately and keeps a recoverable aggregate for 30 days
from its removal instant: `removedAt UTC + 30 × 24 hours`. Travel or DST cannot
change this interval. A trashed record has `createdAt <= removedAt <= updatedAt`, because removal is an update. A restore before `removedAt` is a clock error (`invalidValue`, not expiry), and a command whose instant is earlier than the last update of a record it changes fails with its own clock error. A later sync design owns clock skew between devices.
A transfer's principal and fees move together. Restoration checks references,
versions, paid coverage, and funding and reinstates one effect or returns a
reviewable conflict. Optional history does not retain deleted payload forever.
Final removal follows the scoped retention/security contract and cannot leave
orphan money effects. References to removed evidence may retain a minimal
explanation without the document itself.

Refunds are separate actual records; an unknown purchase may stay unlinked.
Default period spending is expense less accepted refunds on their own financial
dates. Purchase detail also shows lifetime gross paid, refunded, and net cost.
A report may choose original-purchase attribution, but labels that alternate
basis. Partial/cross-currency refunds use accepted amounts and rates; they do
not change the old payment. Expected refunds remain obligations or candidates. A received refund above the
known purchase amount still records all received cash. Flag the excess as an
over-refund or explicit credit for review; do not clamp the actual movement.
A refund can cover components from several purchases. The native refund form records one received movement and divides that amount among the selected purchases. Each link stores its own amount in the purchase currency and any accepted conversion rate. Refund allocations may not exceed received refund money; discrepancies against
original purchase cost remain visible. The excess over a purchase is the sum of the covered amounts of all effective links to that purchase, in the purchase currency, less the purchase cost; trashed links and links to other purchases do not count.

## Bilateral transfers between spaces

A cross-space transfer needs authority over both sides at acceptance. It owns
one ordinary event per space; each movement still refers only to that space's
AccountUnit. A `CrossSpaceTransfer` correlation records opaque side IDs,
accepted amounts/rate, consent scope, side command IDs and linked outcome. Each
space receives only the counterpart metadata explicitly disclosed to its readers.
A correlation reference does not grant access to the other book.

Local Books can transfer money between two writable books registered on the
device. The review captures each book revision, each access revision, the two
amounts and the accepted rate. Acceptance checks both authorities and matches
each side against its correlation before posting. The stores prepare both sides
and use one durable decision to make the pair visible. Opening either book
after a restart completes its side. A retry of the same decision posts no extra
movement. Readers of either book see only that book's side and its opaque
correlation. Single-book commands cannot create, edit, trash or restore a side.
Each book can synchronize its accepted event under its own access rules.
Acceptance across two independent devices requires a separate protocol.

## Obligations, recurrence, and subscriptions

**Design defaults:** support daily, weekly, monthly, annual, selected-weekday,
and interval schedules with a date-only or captured local-time basis. Missing
month days clamp to the last valid day; a rule may choose skip instead. For
ambiguous local times choose the earlier occurrence; shift a nonexistent local
time to the first valid time and disclose the adjustment. Each occurrence has
one identity from rule, effective terms record, and scheduled slot. The terms
record is provenance: an edit of it keeps its occurrences, and the economic
identity is the rule and the slot.

Due processing creates an obligation and review draft by default. An explicit
automation profile may post fully determined inputs; no due date or model
proposal grants authority. Pause skips occurrences in its interval without
backlog; an explicit resume option may propose catch-up. Backlog review retains
all unpaid occurrences with period paging. An edit applies prospectively by
default; a selected range change previews each affected unpaid occurrence.
Paid records never change because a schedule changes.

Many payments can cover one obligation; one payment can cover many obligations.
Coverage is exact and cannot exceed either available payment basis or accepted
settlement amount. Track due, paid, waived, cancelled, disputed, and overdue
amounts separately. A changed source amount requires a reviewed revision.

Subscriptions have effective-dated terms, service-access intervals, trial end,
renewal, prepaid coverage, expected charges, and linked actual payments.
Cancellation stops tracked future renewal only from its accepted effective date;
prepaid access and surviving charges remain. Reactivation adds a new terms
interval. A backdated price edit previews affected unpaid occurrences and leaves
accepted payments unchanged. A reminder has no cancellation or payment authority.
A subscription also stores a type from a fixed list and the last usage answer of
the person with its date. It can store one expense category, which gives its mark
the category color; the category changes no charge, payment or report total. A paying account may carry an expiry date. Decision
points, the charge check, overlaps and payment exposure are derived views; they
never link, pause, cancel or pay.

## Budgets, goals, and purchase plans

Support expense-limit and cash-assignment budgets with explicit mode. Periods
can be day/week/month/year or custom intervals. Use independent versioned
rollover policies: none, positive-only, or signed, optionally capped. Historical
periods recalculate after edits by default; an optional closed snapshot preserves
its basis and shows later divergence without blocking correction of actuals.

A classification split counts once inside one budget. Ordered inclusion rules
resolve overlap within that budget; distinct comparison budgets may use the
same actual but are never added as independent spending. Transfers and asset
purchases do not become consumption by default; fees, interest, and realized
consumed costs do. Savings contributions are transfers or funding, not expense.
Refunds reduce period spending by the chosen report basis. Explicit exclusion
wins over default inclusion.

FundingTarget is one purpose shared by a goal, envelope, and linked plan.
FundingAllocation owns the assignment; each view refers to it. A goal may be
account-linked or pooled. Pooled is the default; account-linked allocations
retain account-unit backing. Protected reserves require a reviewed release.
Cross-currency assignments retain original assigned money and a dated target
estimate; FX changes alter estimated coverage, not received cash. Goal progress
converts coverage with the live rates of the calculation context; the retained
estimate is dated evidence and does not set coverage. If backing
falls, show a shortage rather than silently inventing funding.

Funding targets support fixed contributions, top-up, amount by date, recurring
amounts, priorities, and minimum reserve constraints. Priority ties use explicit
order then stable ID. Forecast assumptions and contribution suggestions do not
assign funds. Daily allowance is nonnegative remaining eligible period capacity
divided by remaining financial days including today; negative capacity shows a
deficit separately. Zero remaining days makes the allowance unavailable.
Cash retention uses FIFO eligible receipt lots matched to eligible consumed
cash by default. Transfers preserve lot age; unknown pre-anchor history remains
unknown. State window and weighted amount basis; it is not a solvency forecast.

Plans support purchase/relocation/repair/other types, nested components, mutually
exclusive variants, required/optional costs, quantities, unit prices, separately
included tax/fee/delivery/contingency, deposits, and running-cost horizon. Retain
low/target/high ranges, dated estimate revisions, provenance and user-set expiry;
unknown costs are missing, not zero. Completion requires fulfillment and settled
required stages or explicit waiver; cancelled plans retain actuals and surviving
commitments. Reopening is explicit. Release only unused reviewed funding.

Payment links are many-to-many across plans/components and actual components.
Allocations cannot exceed an eligible actual amount. Deposit payment creates
cash exposure, not consumed expense; return reduces exposure, retention creates
expense, and dispute retains exposure with uncertainty. Same deposit identity
cannot also become a duplicate standalone net-worth asset.

In the ledger, deposit exposure is a debit and deposit return is a credit on the account unit that moved the cash. Retained deposit is cash-neutral: the exposure already took the money, so retention moves none. A retained deposit names the unit that held the deposit with a zero movement, its component amount is the retained expense, and a retained deposit with a nonzero movement is rejected, so retention cannot reduce a balance a second time. It needs no conversion basis. Plan actuals count the deposit cash once, at the exposure, and count the retained part as consumed cost. A retained deposit does not consume funding again, because the exposure consumed it, and cash retention does not treat it as spending, because its cash left with the exposure.

A purchase plan may carry a wait period and a decision outcome. The wait fixes
its tier and end date when it starts; a later price edit does not shorten it.
The outcome is bought, skipped, or removed and links to no money by itself. A
purchase check is derived from the ledger, budgets, goals, and pay basis and is
not stored. See [purchase decision rules](purchase-decisions/calculation-rules.md).

## Debt, cards, installments, investments, and deposits

Debt supports owed and receivable direction, principal, terms revisions, interest,
fees, waivers/write-offs, and many partial settlements. Overpayment becomes an
explicit credit balance. Cross-currency settlement retains accepted amounts and
rate. Debt principal is distinct from consumed expense. Interest/fees are expense;
write-off is a labelled noncash result. Linked debt and liability account represent
one economic position in net worth and must not both be added.

Credit accounts support negative signed balance, positive displayed debt, and
positive balance for overpayment. Initial types are bank/cash/savings/deposit;
credit and investment rules remain later full-catalog slices. Funded card expense
moves assigned category funds to the repayment reserve atomically. Repayment
transfers cash to the card and consumes that reserve, without another expense.
Old debt uses an explicit opening and separate repayment target. Refunds,
statement credits, corrections, and fees preview their distinct liability,
spending, and reserve changes.

Installments record purchase cost once and generate principal obligations whose
sum equals that cost after explicit final-unit distribution. Principal repayment
is not another purchase expense. Interest/fees and early settlement terms remain
separate user inputs; cancelling a schedule does not waive outstanding principal.

Asset identity is distinct from currency. Support shares, funds, bonds, crypto,
and manually valued real assets in later slices. Record fractional quantities,
trades, cash movements, fees, distributions, asset transfers, corporate actions,
and ownership share. Initial positions accept unknown cost basis; unknown realized
result is not zero. Cost-basis policy supports FIFO, average, and selected lots;
FIFO is default and each result retains its selected policy. Cash contributions
and withdrawals remain external flows, not gains. Provide time-weighted and
money-weighted return with explicit method and unavailable states. Manual quotes
may override source quotes for a selected valuation; retain both. Quote freshness
is instrument/source policy, not one universal duration.

Deposit scenarios support simple/compound interest, capitalization interval,
ACT/365, ACT/360, and 30/360 conventions, dated rates, user-entered taxes,
withdrawal and early-close terms. Estimates do not record interest income.
Only accepted received interest creates a movement. Legal or tax compliance
calculations are outside the owner-approved scope.

## Life tools and derived results

Contexts link operations, plans, obligations and places without copying actuals.
Default context links reference full records; optional shares must reconcile
when the view claims apportioned totals: each context holds one effective share of the target, and the shares sum to the available amount. A report view only caps the shares at the available amount, so partial shares are valid there. Overlapping full-reference contexts
are not summed into a global total. Sharing a context cannot bypass space access.
Locations are optional manually supplied values or permission-based captures;
no background tracking is implied. Retain supplied accuracy and deletion scope.

Jobs and shifts use effective-dated pay terms, fixed/hourly/piece amounts,
unpaid breaks, optional overtime multipliers, and user-entered deductions.
Work estimates remain separate from paid income. The order of the jobs in the life book is the order the person chose; every job list shows it. A job month compares the estimated net pay of its shifts with the linked income records of the same month; the difference is received minus estimate, and an estimate that cannot be calculated has no difference. Split bills separate cash paid,
personal consumed share, participant receivables and settlements. Reimbursement
reduces the receivable, not new income or a second reduction of personal expense.
Disputed or forgiven shares need explicit settlement revisions. The disputed amounts of a share at the cutoff must not exceed the share amount. The disputed value in a summary is the lesser of the disputes and the outstanding amount, so a later payment or forgiveness supersedes a dispute.

Shopping lists support quantity/unit/discount/tax estimates and link checkout
to an actual; estimates do not move cash. Habit baselines and avoided-spending
comparisons are estimates. A rule version is a record revision, and a result captures the revision it used. A recalculation uses the current rule baseline. An occurrence that states its own estimate keeps that value after a baseline edit. Warranty records link an
item, proof, terms, dates and reminders; a wishlist is a plan, not another asset
or expense. A warranty reminder is not proof of legal cover.

A not-spent amount from a skipped purchase is an estimate. It is not income or
funding, and only a confirmed transfer or funding allocation counts toward a
goal; this also settles the habit and weekend savings rule. A purchase review
keeps its answer after an edit or a refund and leaves all rates when its actual
is deleted. A return window is a reminder date, not a refund. A spending
commitment becomes stricter at once and less strict only after a fixed delay.
It cannot block a payment or an entry, and it differs from a classification
rule and a protected reserve. A spending challenge is evaluated from actuals,
not from check-ins, and is Unknown while a draft or unreviewed capture is in
scope. See [purchase decision rules](purchase-decisions/calculation-rules.md).

Reports, forecasts, statistical facts, AI runs and charts read CalculationSnapshot
inputs. A snapshot states access scope, cutoff, selected revisions, date/currency
basis, rate/quote/source vintage, formula version, missing coverage and assumptions.
Current reports recompute after edits; retained snapshots stay historical and
show stale status. A snapshot is created with active metadata at the initial revision. An unavailable result states one reason, equal in the value and the coverage. AI proposals reference expected revisions and require a separate
accepted command. Personal profile inputs are optional unless a chosen formula
requires them. No profile value is inferred merely to fill a gap.

The [calculation foundation](calculation-foundation.md) implements the common read
basis and typed execution boundary. [Exact numerical contracts](numerical-contracts.md)
keep fractions and units through intermediate steps. An explicit quantization policy
selects the final decimal scale and rounding direction. [Numerical estimates](numerical-analytics.md)
retain conditional error evidence and do not replace exact ledger amounts.

## Independently worked acceptance examples

| Scenario | Expected result |
| --- | --- |
| Opening EUR 100; expense 12.50; correction to 10; fresh expense 5 | As-of balance 85 after relaunch. Repeating either command changes nothing. |
| Opening EUR 100 on Oct 1; Sep 30 expense 20; Oct 2 expense 10 | Oct 2 balance 90; Sep expense remains in Sep reports; pre-Oct balance basis is unknown. |
| Opening EUR 100 on Nov 1; Nov 2 expense 10; imported history Oct 31 expense 40, Oct 1 expense 7, Dec 31 of the earlier year expense 1000 | Each balance on each date equals the balance of the book without the history: Nov 2 balance 90, each balance before Nov 1 unknown. The history counts in the reports of its months. |
| Today Oct 3; opening 100; Oct 5 accepted expense 25 | Today's balance 100; Oct 5 as-of balance 75; forecast includes 25 once. |
| EUR transfer source -100/destination +100; fee -2 | Combined cash decreases 2; transfer principal is no income/expense; expense is 2. |
| Equal three-way split of EUR 10 | Stable recipients receive 3.34, 3.33, 3.33; sum is 10 exactly. |
| Eligible balances +100 and -30; assignment 80 requested | Available 70; request reports a shortage 10 and cannot claim fully backed funding. |
| Obligation 900; accepted coverage 300 | Unpaid need 600; balance contains the 300 payment only once. |
| Eligible 500; goal and plan share assignment 300 | Unassigned 200; neither view creates another 300. |
| October purchase 480; November refund 480 | October default net expense 480, November -480; lifetime purchase net zero. |
| Trash transfer then restore twice | Both principal sides and fees leave active totals together; first restore returns one effect, repeat returns its known result. |
| Import rows valid10/duplicate5/missing-rate/invalid-date | Reviewed valid-only selection records 10 once; other rows retain distinct review/error status. |

These are specification inputs, not observed tests. Each runtime slice must
record red/green and persistence/failure evidence. Use fresh current-format
stores; do not add migrations or unreleased backward compatibility. This policy
does not authorize deletion of existing data.
