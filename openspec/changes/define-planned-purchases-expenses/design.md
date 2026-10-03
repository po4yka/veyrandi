# Design

## Context

See `proposal.md` for motivation. Current planning documents cover wishlist
items, goals, travel, forecasts, cash assignments, and actual records separately.
This change links those contracts through a dedicated purchase/expense plan.

## Goals / Non-Goals

**Goals:** One planned-spending family with a full-screen entry, shared financial
ownership, complete journeys, and explicit calculation and lifecycle boundaries.

**Non-Goals:** App implementation, final visual design, merchant lookup, booking,
payment, automatic external action, new dependency, or schema compatibility.

## Decisions

- Use one plan family with purchase and expense types. Separate screens for each
  type would duplicate funding and actual matching; filtered views preserve both
  kinds within the requested dedicated destination.
- Keep item characteristics/variants and event components/milestones distinct.
  A single future transaction is insufficient for advances, refundable deposits,
  multiple currencies, or payment deadlines separate from fulfillment.
- Reuse allocation and obligation identity across goals, budgets, trips, and
  plans. Copying totals into another balance would hide double assignments and
  deductions. Funding owners confirm any reassignment or release.
- Separate estimated cash requirement, consumed cost, assignment, actual paid
  amount, and remaining obligation. A recoverable deposit still needs cash.
- Preserve plan state, commitment, settlement, and fulfillment as separate facts.
  A booked event can be unpaid; a cancelled intention can retain actual charges.
- Keep scenarios and optional AI explanations derived and reviewable. Existing
  financial core rules own money and comparisons; no model can apply a plan.
- Keep warranty and trip behavior under existing owners. Links add context without
  recreating purchases, service events, transactions, or contribution records.

## Future test boundaries

Pure core boundaries own estimate validation, component totals, allocation limits,
forecast inclusion, paid-stage matching, refund classification, and lifecycle
effects. Persistence owns plan revisions and source links. UI state stays on the
main actor; background estimates and retrieval honor cancellation and source
version changes. Add modules only when the selected implementation slice needs them.

Test through observable plan and finance services with synthetic data: missing
prices, stale rates, inclusive fees, mixed currencies, competing reservations,
linked goals/bills, partial payments, transaction edits, revoked books, deposits,
cancellation, refunds, past deadlines, and failed saves. UI/e2e/screenshot checks
must cover creation, filtered empty state, details, approval, privacy, and recovery.

## Risks / Trade-offs

- Forecast appears guaranteed → show assumptions, missing data, and dated estimates.
- Plan duplicates funded cash or paid spending → shared identities and allocation limits.
- Cancelled event hides surviving liability → retain commitments and unsettled actuals.
- Unknown price looks free → distinguish incomplete estimates from explicit zero values.
- Scope expands into procurement → references remain manual; external actions need separate scope.

## Later implementation decisions

Primary navigation placement, detailed visual layout, estimate staleness, shared
allocation granularity, completion rules, deposit accounting, rounding, and reminder
defaults need the selected implementation journey's specification. No choice is
required to document those bounded paths now. Pre-release data rules remain active.
