# Design

## Context

Deposit money has three ledger events. A deposit exposure is a debit (outgoing) on the unit that paid. A deposit return is a credit (incoming). A retained deposit is the part the payee keeps. It becomes expense. The money already left with the exposure, so retention must not move money again.

Before this change a retained deposit was a debit like an expense. The ledger therefore reduced the balance twice for the retained part. Plan actuals already assumed one outflow: `PlanActualState.include` skips gross for a retained deposit and adds it to consumed cost. Funding use resolution and the default cash retention spending set still assumed that a retained deposit was an outgoing movement.

## Decisions

- The representation is a neutral movement. A retained deposit component has one or more movements on the account units that held the deposit, and every one has a zero amount. The component amount is the retained expense. This keeps the account attribution that reports, budgets and drafts read from movements, and it keeps the rule that a component has at least one movement. Rejected alternatives: a component with no movement (every report row and budget account slice reads the account from a movement, and an event needs a movement); an offsetting pair on one unit (it shows inflow and outflow in cash reports and consumes cash retention lots twice); a separate deposit holding unit credited by the exposure (it changes the exposure rule and risks a duplicate net worth asset, which the domain model forbids).
- `AccountMovement` accepts a zero amount. The type does not know the purpose of its component, so it cannot decide. `LedgerEvent` validation decides: a nonzero movement is required for every purpose except the retained deposit, and a zero movement is required for the retained deposit. The error names stay: `zero money movement` for a zero movement on another purpose, and `retained deposit cash movement` for a retained deposit with money.
- A retained deposit needs no accepted conversion basis and no mixed-denomination check, because a zero movement converts to zero. The check order in `validateMovementMoney` runs the retained deposit branch first and skips the amount comparison.
- Plan actuals: no code change. The result for exposure 500, return 300 and retention 200 is gross paid 500, refunded 300, net cash paid 200, consumed 200 and refundable exposure 0. A test records it.
- `PlanActualDepositValidation` already ties a retained deposit actual to a retained settlement and caps the settlement shares by the component amount. The component amount is still the retained expense, so no change is needed. The ledger rule makes the movement side of the representation hold for every deposit actual that the planning area reads.
- Funding use: `FundingUseResolution` marks a component as outgoing when its purpose is in an allowed set and its movements are all negative. A retained deposit has zero movements, so it is not outgoing. Remove it from the allowed set so the set states the rule. A funding use that names a retained deposit as the consumed actual fails with the existing missing reference error. The funding that paid the deposit is consumed by the exposure.
- Cash retention: the replay treats a negative movement as spending of lots, a positive movement as a receipt, and so would treat a zero movement as a spend of zero. `CashRetentionStep.ordered` skips zero movements. The default `spendingPurposes` drops the retained deposit, because the retained part left cash at the exposure, which is not a spending purpose either. A caller who passes the retained deposit explicitly gets no consumption for it. Known limit: the age of the cash that paid a retained deposit is not reported. It would need a link from the retention to the exposure movement, which no feature asks for yet.
- Reports: `ReportRowSelection.accountShares` weights each account by the absolute movement amount. A retained deposit has all-zero movements, so each movement counts as weight one. The row keeps the expense flag, and the cash flow amounts are zero.
- Budget spending already counts a retained deposit component amount as consumption and reads the accounts from the movements, so an account-restricted budget still matches. A test records it.
- Drafts: the purpose already names the direction. A retained deposit draft is complete with one account unit and a positive amount, as before. Only the spec text changes, from outgoing to neutral.
- Public test boundaries: `LedgerEvent` and `LedgerBook.balance` for the ledger rule, `LedgerBook.activity`, `PlanActualEngine.evaluate`, `FundingUseResolution.effective`, `CashRetentionEngine.evaluate` and its request, and the financial report API for rows.

## Risks / Trade-offs

- A zero movement is unusual in a ledger. The rule is narrow, it is enforced in one place, and any other purpose with a zero movement still fails.
- Code that treats every movement as a cash event must skip zero movements. The consumers checked are balance (adds zero), cash retention (skips), funding (not outgoing), reports (zero cash flow), budgets and activity (use the component amount). Any new consumer of movements must read this rule.
- Cash retention does not age the cash that paid a retained deposit. This is documented, not hidden.

## Migration Plan

None. The app is unpublished. A retained deposit event with a nonzero movement is now invalid and no code converts it. Rollback is reverting the commits.
