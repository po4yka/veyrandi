# Planned spending calculation boundaries

Status: Pure Core calculations are implemented. F-203–F-205 and F-207 own
these rules; product UI and durable execution remain planned. See the
[financial runtime](../remaining-financial-calculations.md). Amounts below are
synthetic in one currency; they demonstrate planning checks, not user advice.

## Estimate and cash need

Compute each component from quantity and its stated unit price, then add only
separately specified fees, tax, delivery, and contingency. Record what a quote
already includes. For two items at 100 plus one delivery fee of 20, the total is
220. Missing components make the total partial, not zero or complete.

Low/target/high values use one disclosed scenario basis; low must not exceed
target, and target must not exceed high. Do not combine mutually exclusive
variants as simultaneous spending or describe the range as a probability.
Retain original currencies and rate dates. Unknown conversions block the affected
combined amount. Use checked exact arithmetic and retain rational conversion until an explicit
quantization boundary. Posted proportional parts use largest-remainder residual
allocation with stable-ID ties.

For an unchanged 900 payment obligation, a confirmed 300 advance leaves 600
unpaid. Link the advance once. A paid stage is replaced by its actual basis in
the forecast; it cannot remain as another future deduction. Cost changes need
a reviewed revision of the remaining obligation, not a rewrite of the payment.
Unresolved remaining components qualify the unpaid amount.

Refundable deposits belong in cash required. Their consumed-spending basis is
separate. A relocation with transport 400, service 250, and deposit 600 needs
1250 cash while its stated expected consumed cost is 650. The deposit has a
separate 600 exposure; it is not guaranteed recoverable cash. Returned, retained,
or disputed deposits need actual evidence and the selected ledger classification.

## Funding and forecast

Reuse one allocation identity across a plan, savings goal, and funded category.
A goal with 300 assigned to a plan contributes 300 once; it does not create 600
available funding. With 500 eligible cash and 300 assigned, only 200 is unassigned.
A new 250 request has a 50 shortage. Expected pay and promised refunds do not
increase actual cash. Credit and investment valuations follow existing funding
eligibility rules.

Remaining cash need, unassigned funding need, and desired future contributions
are different figures. Assignments consumed by actual payments cannot remain
fully available. The forecast starts from its stated balance cutoff and includes
unpaid obligations once; pre-cutoff paid amounts are already reflected in that
balance. Reuse linked bills, installments, trip costs, and funding targets through
their identifiers. Show future income and rates as assumptions.

Timing scenarios do not change the saved plan or allocations until accepted.
Per-period contributions require a defined remaining amount, eligible periods,
and deadline. A past deadline or no remaining period cannot cause division by
zero or a claim of feasible funding. Multiple competing plans need explicit
allocation priority and cannot each spend the same available pool.

## Actuals, refunds, and lifecycle

Compare estimated and actual values only under compatible scope, quantities,
currency, and included components. A 500 estimate matched to a 480 purchase has
a 20 favorable variance. A later confirmed 480 refund gives gross paid 480,
refunded 480, and lifetime purchase net spending zero. Default period reports
attribute the refund to its own financial date; they do not rewrite the purchase
period. Do not subtract the refund twice or treat
expected refund as received cash. Foreign-currency or partial refunds may leave
a different net result.

Allocations across plans cannot exceed the transaction's eligible amount. Refunds
must link to their own records and the covered allocation. Edits, deletion, access
changes, and reversals invalidate dependent totals and require reconciliation.

Cancelling a plan excludes cancelled intentions according to the selected
forecast policy, but keeps surviving commitments, charges, and unsettled deposits
visible. Release only reviewed unused funding. Archiving changes visibility;
it does not erase debt, reverse transactions, or cancel an external contract.
Fulfillment and payment remain separate from intention status. Completion
requires fulfilled required components and settled required stages or explicit
waiver. Reopening is an accepted action; archiving changes visibility and trash
has 30-day recovery. Use the [domain model](../domain-model.md) and
[logical data model](../data-model.md) for accepted date, funding and lifecycle
contracts. These rules still need observed spec scenarios and tests in each slice.
