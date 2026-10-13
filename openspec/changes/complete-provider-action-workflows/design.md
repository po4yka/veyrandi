# Context

Owners: F-130–F-133; service-models provider terms/results/evidence; integration architecture; domain/data/product decisions; DESIGN.md. Eligibility is synthetic and does not establish a real supported provider.

# Decisions

A current-book session store owns execution grants, immutable action requests, provider outcomes, mandate/card/dispute state and confirmed financial evidence links. Read-only CN source credentials and personal-interface grants grant no execution rights. Every action requires an action-specific active grant, current book/role/account, validated recipient/scope, an unexpired quote where applicable and an explicit review snapshot. Grant/result references and request generation cannot be inferred from a callback or an AI proposal.

A separate synthetic receiver store models provider receipts so uncertain completion can resolve by original identity. Unknown/pending outcomes offer status lookup or provider reopening and cannot resubmit blindly. A proved failed/not-sent request may retry the same identity; duplicate callbacks keep one outcome/economic event. Confirmed financial receipts have source evidence and link/create through existing Expense/Transfer/Refund boundaries after a separate ledger review. Opening the provider or preparing evidence creates no actual.

Mandate confirmed state is separate from pending mutations and local reminders. Card restrictions retain card/merchant scope without security codes/numbers and never cancel a service. Disputes retain selected evidence, eligibility/destination, status history and partial refunds; expected refunds are not cash.

# Public boundary and validation

HTML controls and resulting session effects through mockup_runtime.cjs, with observed red/green per vertical slice. Callback/permission/failure selectors are review-only synthetic inputs. Run focused tests, affected connection/purchase/Settings/index regressions, strict OpenSpec, repository checks and representative normal EN/larger RU/hidden renders. Native authorization, quote/recipient validation, provider status/receipt lookup, actual execution, wallet/card restrictions and durable replay remain unrun. No Swift production behavior changes, so native TDD is not applicable.
