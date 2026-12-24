# Financial model

Status: accepted design, 2026-10-03. The app has a persistent ledger that follows
these contracts. The [living specs](../development-workflow.md) own the exact built behavior.

The [product decisions](../product-decisions.md) records the owner's policy.
[Domain model](../domain-model.md) defines terms and deterministic financial
rules. [Logical data model](../data-model.md) defines identities, relations and
integrity. This document explains their application boundary. Storage has its
own contract in [storage and sync](storage-and-sync.md).

## Five data kinds

| Kind | Meaning | Effect on confirmed account balances |
| --- | --- | --- |
| Actual ledger | Accepted events that record money movement; openings establish a separate dated basis. | Active movements affect the selected as-of balance once. |
| Source evidence | An external observation, document reference, or user-supplied basis. | None before an accepted ledger command. |
| Obligations | A due amount, recurring occurrence, installment or surviving commitment. | None merely because it is due. |
| Plans and allocations | Intended spending, desired funding and assignments of received eligible money. | Assignment does not move money. |
| Derived results | Balances, budgets, forecasts, valuations, comparisons and AI explanations. | None; results have no ledger-write authority. |

A bill, purchase plan, and actual payment can refer to one cost. Link them without
another deduction. External payment execution is separate from recording its
observed outcome. A future-dated actual is accepted but lies outside today's
as-of balance. Upcoming views distinguish it from an unpaid obligation.

## Core aggregates

| Aggregate | Responsibility |
| --- | --- |
| `Space` | Financial ownership and access boundary; local use needs no registration. |
| `Account` and `AccountUnit` | Stable account identity and a separate balance unit for each currency. |
| `AccountOpening` | Editable accepted balance at the start of one financial day per unit. |
| `LedgerEvent` | Accepted financial event, date roles, components, movements and revision. |
| `EventComponent` | Expense, receipt, fee, transfer or other typed part with its own monetary basis. |
| `AccountMovement` | Nonzero signed effect on one account unit in that unit's currency. |
| `ClassificationSplit` | Apportioned report classification with no second movement. |
| `SourceEvidence` and `Draft` | Provenance and recoverable reviewed candidate before acceptance. |
| `Obligation` and `PaidCoverage` | Due basis and exact many-to-many links to accepted payment portions. |
| `FundingTarget` and `FundingAllocation` | Shared purpose and received-money assignment reused by goal, envelope and plan views. |
| `PlannedSpending` and `Context` | Estimate/lifecycle and links across records without copying actual effects. |
| `CommandResult` | Durable payload-bound operation outcome for retry after interruption. |
| `TrashGroup` | Grouped removal and one restoration within 30 days. |

These are logical business aggregates, not final SwiftData classes. Core owns
exact values and deterministic rules. Application owns accepted commands and
queries. Persistence owns atomic durable records, attachments and recovery.
Integration DTOs and UI state cannot become the financial source of truth.

The full catalog also uses effective recurrence/subscription terms, budget
periods, goal/plan estimates, debt settlements, card reserves, trades/positions,
quotes/valuation methods and life-tool records. Their relations and financial
constraints are in the domain/data models. Implement physical records when the
corresponding bounded slice needs them.

## Money and time boundaries

Fiat money is the first supported monetary scope. Use checked exact base-ten
values and explicit currency IDs, never binary floating point. Movements are
nonzero; an opening may be zero. There is no product amount ceiling, but finite
representation errors must reject a command without changed balances. The
domain model defines entry precision, half-even conversion and residual-unit
allocation. Asset quantities and rate precision have independent rules.

Retain original money, accepted account money and each conversion basis: direction,
rate, source, reference date, observation time and manual override. Refreshing a
rate cannot rewrite an accepted historical movement. The reporting currency is
one application setting; changes affect reports, not account-unit identity.

Retain required financial date, optional event instant and captured device zone,
source local dates, booking/value dates and recorded instant separately. Reports
default to financial date and may use another named basis. Device-zone changes
do not silently move stored reporting days.

An opening anchors balance at the start of its day. Only movements on/after that
day enter subsequent as-of balances. Earlier events remain in history/period
reports without another contribution to the opening. Pre-anchor balances have
an unknown or explicitly inferred basis. Opening edits preview recalculation;
reconciliation adjustments remain separate accepted events.

## Account effects, funding, and refunds

An expense 120 split 80/40 reduces its account by 120 once. Split totals reconcile
with eligible component amount, including an explicit uncategorized part.
Category is optional. Tags and exclusions affect report scope, not cash movement.
A mixed payment can contain expense and transfer components; one event amount
cannot adequately represent all their effects.

A transfer groups source and destination principal plus separately classified
fees. Principal is neither income nor consumed expense. Cross-currency sides
retain accepted amounts without requiring equal numeric values. Trash and restore
apply to the whole group. Negative balances are valid and show a deficit. Default
funding nets eligible signed balances, exposes shortages, and creates no credit
funding. Expected pay, promised refunds and asset valuations are not received cash.

With 500 eligible cash and one 300 assignment, unassigned cash is 200. The goal
and linked plan refer to that same assignment rather than creating 600. A 300
actual payment against an unchanged 900 obligation leaves 600 unpaid. The
payment appears in its account once; paid coverage replaces that stage in the
future deduction basis. Cross-plan allocations cannot exceed eligible actual
amount. Consumption, reassignment and release are accepted commands.

A cross-space transfer has a disclosed correlation and one event per space.
Recheck authority over both sides and commit the local pair atomically; a later
distributed route needs explicit pending/conflict outcomes. Never put foreign-space
movements inside one event.

Refund is a separate actual linked to the purchase when known. Default net
spending uses the refund's own period; purchase detail also shows lifetime gross,
refund and net. Over-refunds preserve received cash and show the discrepancy
without clamping the actual amount. Deposit exposure, returned money, retained cost and outstanding
obligation remain separate. Cancellation does not erase payments, surviving debt
or an external contract. Debt principal repayment cannot duplicate purchase
expense; interest/fees are distinct. Asset contributions are not market gains.

## Command and review lifecycle

1. Receive scoped user input or evidence into a recoverable draft with destination.
2. Validate exact money, date roles, access, expected versions, references and matches.
3. Preview changes to movements, classifications, paid coverage and funding.
4. Submit one operation ID bound to the canonical reviewed payload.
5. Commit accepted effects, affected versions and CommandResult atomically.
6. Publish read projections only after durable acceptance; invalidate dependent
   calculations. A failure retains a draft and precise outcome without false success.

A repeat with the same ID and payload returns the known result. A changed payload
with that ID conflicts. Two equal-amount purchases can have separate identities.
External IDs are scoped to source/account; fingerprints suggest possible matches,
not proof of duplicates. Provider corrections are reviewed; they cannot overwrite
user-corrected history. Edits replace the previous financial effect once.

Manual batches are atomic. Import supports an explicit reviewed valid selection;
its accepted subset is atomic, or uses disclosed bounded atomic chunks with durable
row outcomes. No undisclosed partial result is permitted. Detailed audit is optional;
revision and idempotency bookkeeping always remain. Trash excludes effects immediately
and is recoverable for 30 days, with reference validation before restoration.

## Derived snapshots and implementation evidence

A result records access scope, input IDs/revisions, cutoff, date basis, formula
version, currency/rates/quotes, source vintage, missing coverage and assumptions.
Current views recalculate after correction; saved snapshots stay historical and
show stale status. AI can explain a basis or prepare a draft; it cannot grant
payment or ledger-write authority.

Use the independently worked examples in the domain model as test inputs. Before
runtime acceptance, observe precision round-trip, linked transfer/fee failure,
split reconciliation, repeated operation, distinct equal purchases, opening/date
cutoff, deficit funding, paid-stage replacement, refund-period treatment, shared
funding, trash/restore and stale snapshot handling. Storage must prove reopen,
failed-save rollback and retry after interrupted acknowledgement.

Use synthetic values and fresh current-format stores. No migration, legacy
decoder or backward compatibility path is authorized before first confirmed
App Store publication. This document does not authorize deletion of existing data.
