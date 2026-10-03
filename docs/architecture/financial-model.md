# Financial model

Status: Proposed. These contracts guide future implementation. They do not
describe a persistent ledger or behavior already implemented in the app.

This model follows the [product brief](../product-brief.md), the records family,
[planned spending rules](../planned-spending/calculation-rules.md), and the
[personal financial facts](../insights/README.md). Storage is a separate concern
in [storage and sync](storage-and-sync.md).

## Five data kinds

| Kind | Meaning | Effect on confirmed account balances |
| --- | --- | --- |
| Actual ledger | Reviewed events that record money movement or an explicit opening or adjustment basis. | Account movements change the selected accounts. |
| Source evidence | An external observation, document reference, or user-supplied basis for a candidate or record. | None before an accepted ledger command. |
| Obligations | An amount due, recurring occurrence, installment, or other surviving commitment. | None merely because it is due. |
| Plans and allocations | Intended spending, desired funding, and assignments of eligible existing funds. | No movement merely because money is assigned. |
| Derived results | Balances, budgets, forecasts, valuations, comparisons, and AI explanations from stated inputs. | None; a result has no ledger-write authority. |

A due bill, a proposed purchase, and its actual payment can refer to one cost.
They remain different records with explicit links. A forecast must not count
all three as separate future deductions. External payment execution, when in
scope, is also separate from recording its observed outcome.

## Proposed entities

| Entity | Responsibility |
| --- | --- |
| `Space` | Financial ownership and access boundary for a private or explicitly shared book. |
| `Account` | Stable identity, account type, currency, opening-event reference, and inclusion policy. |
| `LedgerEvent` | One accepted financial event with identity, type, source links, and revision. |
| `AccountMovement` | The signed effect of that event on one account in that account's currency. |
| `ClassificationSplit` | An apportioned report classification; it does not move an account again. |
| `SourceEvidence` | Minimal provenance and retained source fields needed to explain or reconcile an observation. |
| `Draft` | Editable candidate, validation errors, duplicate hints, and review state before commitment. |
| `Obligation` | Due amount, occurrence identity, schedule basis, and links to paid coverage. |
| `PlannedSpending` | Intention, estimate components, dates, lifecycle, and linked obligations or actuals. |
| `FundingAllocation` | One assignment identity reused by budget, goal, and purchase-plan views. |
| `Context` | A life event such as a trip, move, or renovation that links records and plans without another account effect. |

These names are domain candidates, not SwiftData models or a final database
schema. Use stable identifiers across adapters. Keep a record's owning space
explicit; changing the active screen cannot change an operation's destination.
Cross-space transfers and shared account ownership need a separate contract.

## Money, dates, and provenance

Use `Decimal` values or explicit integer minor units with a currency identifier.
Fiat amounts carry an ISO currency code; asset quantities and crypto identifiers
have their own precision and unit rules. Define parsing, sign, overflow, rounding,
and precision before calculation. Display localization cannot reinterpret a
stored amount. Do not use binary floating point for ledger money.

Retain transaction currency, original amount, account amount, and each accepted
conversion basis. An FX basis includes direction, rate, source, reference date,
retrieval time where applicable, and manual-override status. A current rate or
market quote cannot rewrite an accepted historical account movement.

Separate date-only due dates from observed instants. Preserve the effective
financial date, optional event time, time-zone basis, source date, and recording
time when present. A device time-zone change must not silently move an event to
another reporting day. Missing dates, rates, or units remain missing.

## Account effects and classification

The proposed event owns its account movements. An expense of 120 split into
categories 80 and 40 still reduces its paying account by 120, not 240. Split
amounts must reconcile with their eligible classification basis. Exclusions and
tags change report scope; they do not alter the account movement.

A transfer links source and destination movements as one event. Its principal
is neither ordinary income nor spending. A fee has its own paying account and
expense classification. A cross-currency transfer preserves both accepted
amounts; equal numeric values are not required across different currencies.
Opening balances and reviewed reconciliation adjustments remain distinguishable
from period income and expenses. Count the referenced opening event once; an
account field cannot introduce a second copy of that baseline.

Debt or credit-card principal and interest need distinct treatment. Recording a
repayment cannot count the original purchase as another expense. An investment
trade links exact units, price, fees, and cash movements; a contribution is not
a market gain. A valuation uses dated prices and rates and does not create cash
or eligible budget funding. Cost basis and return methods remain feature choices.

## Shared funding and paid coverage

Use one funding identity across a goal, funded category, and purchase plan.
With 500 eligible cash and 300 assigned, unassigned cash is 200. Showing the
same 300 in a goal and its linked plan does not create 600 of funding.
Expected wages, unused credit, expected refunds, and asset valuations are not
received cash. Account eligibility and negative-balance policy need explicit rules.

Link paid coverage by actual event and allocated amount. A confirmed advance of
300 against an unchanged 900 obligation leaves 600 unpaid. The paid stage leaves
the future deduction basis once; the account already includes its movement.
Allocations of one transaction across plans cannot exceed its eligible amount.
Consumption, reassignment, and release of funding are reviewed commands, not
independent totals maintained by each screen.

A refund is its own actual record linked to the covered event or allocation.
Gross paid, refunded, net spending, deposit exposure, and outstanding obligation
are separate figures. An expected refund adds no balance. Cancelling or archiving
a plan does not reverse actual records, cancel an external contract, or remove
surviving debt. Provider reversals need review under the chosen settlement rules.

## Command and review lifecycle

1. Receive user input or scoped source evidence into a draft with its destination.
2. Validate money, dates, account rules, source links, and possible duplicates.
3. Preview the exact changes, affected balances, classifications, and paid coverage.
4. Submit one command with an operation identifier and expected record versions.
5. Apply the declared commit policy through the persistence owner. Report success
   only after the accepted effects and operation result are durably recorded.
6. Publish new read projections and invalidate dependent results; retain a
   recoverable draft or precise failed/partial outcome when commitment fails.

An operation identifier describes an attempted command, not an amount. Repeating
that operation returns its known result without a second event. Two purchases
with equal amounts can remain different. Source IDs are scoped to their source;
content or time fingerprints identify possible matches, not confirmed duplicates.
Bind the operation identity to its reviewed payload. A changed command cannot
reuse that identity to create different effects.

User corrections have their own reason and revision. A provider's later source
revision must not overwrite reviewed values silently. Present changes for
reconciliation. Edits replace the prior financial effect exactly once; linked
actuals, funding, forecasts, and facts are then recomputed or marked stale.

Keep minimum evidence sufficient for provenance and dispute review. Raw payloads
and attachments need a defined purpose, retention, and scoped deletion policy.
This model does not require an infinite raw archive. Deleting evidence cannot
silently delete its ledger event; deletion authority and retained explanations
must be defined before the feature is implemented.

## Derived snapshots and validation

A result records space and access scope, selected inputs, ledger revisions or
cutoff, date range, formula version, rates and quote dates, statistical vintage,
and assumptions where applicable. Keep observed totals separate from projections.
Missing coverage, incompatible units, stale inputs, and uncertainty must be visible.
An AI answer can explain this basis; it cannot become payment or ledger evidence.

Before implementation, test transfer and fee failure, split sums, repeated
operations, same-amount distinct purchases, paid-stage replacement, shared funding,
refund revisions, and stale snapshot invalidation. Use synthetic values and fresh
current-format stores. No migration, legacy decoder, or backward compatibility
path is authorized before first confirmed App Store publication. This document
does not authorize deletion of existing local data.
