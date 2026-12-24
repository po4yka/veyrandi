# Feature and journey gap review

The [product decision baseline](../product-decisions.md) establishes the complete
200-feature target, the languages of F-083 and iPhone/iPad first release, local-first stages and
mandatory E2EE for later sync. All routes use device, iCloud or supported direct
user connections; no application backend. Conditional features retain their IDs
but require provider/security/rights evidence before activation. The
[domain model](../domain-model.md) and [data model](../data-model.md) define their
shared business and persistence contracts.

Updated 2026-10-11. The prior catalog had 86 planned features. The review added
27 owning features and 63 user journeys, bringing that catalog stage to 113
features. The later [personal fact family](../insights/README.md) extends it;
the [registry](README.md) gives the current total.
An entry is a scope record, not runtime evidence; the status line of each feature
gives its state. Existing IDs remain stable.

The review compared the referenced functional scope with the prior catalog and
checked important additions against primary sources. Source comparisons,
citations, report exports, and media remain ignored local materials. Public
documents contain only this application's requirements. Historical examples do
not establish current service availability. Unsupported claims, source conflicts,
market coverage, commercial terms, and service formulas are not adopted as facts.

## Missing owning features

| Gap | Added owner | What was missing |
| --- | --- | --- |
| Connected financial data | [F-090](connections/f-090-read-only-account-connections.md), [F-091](connections/f-091-connection-lifecycle-and-history.md), [F-092](connections/f-092-bank-feed-review-and-settlement.md) | Bank coverage and consent, reconnect/revoke, history continuity, source freshness, pending-to-settled review and matching. F-019/F-020 only describe eligible event capture. |
| Transaction classification and integration | [F-093](connections/f-093-transaction-category-splits.md), [F-094](connections/f-094-personal-data-api.md), [F-095](connections/f-095-spreadsheet-export-destinations.md) | A transaction split differs from participants in a bill. Add explicit personal API authority and spreadsheet destinations beyond portable file export. |
| Funding actual money | [F-100](planning-additions/f-100-cash-backed-funding.md), [F-101](planning-additions/f-101-budget-reallocation.md), [F-102](planning-additions/f-102-category-funding-targets.md), [F-103](planning-additions/f-103-cash-retention-age.md) | Cash-backed assignments, overspending cover, reviewed target-based funding and retention age differ from expected pay and period limits. |
| Repayment and growth models | [F-104](planning-additions/f-104-debt-payoff-scenarios.md), [F-105](planning-additions/f-105-credit-card-reserves.md), [F-106](planning-additions/f-106-capital-growth-scenarios.md) | Compare debt payoff schedules, reserve cash for card repayment, and show capital-growth assumptions separately from actual debt, deposits and holdings. |
| Service discovery and action | [F-110](experience-additions/f-110-ledger-subscription-discovery.md), [F-111](experience-additions/f-111-recurring-charge-review.md), [F-112](experience-additions/f-112-external-cancellation-assistance.md), [F-113](experience-additions/f-113-bill-negotiation-requests.md) | Find and review recurring candidates; detect amount or recurrence changes; request cancellation or bill negotiation with explicit authorization and outcomes. |
| Credit, security and access | [F-114](experience-additions/f-114-credit-monitoring.md), [F-115](experience-additions/f-115-user-owned-encrypted-file-sync.md), [F-116](experience-additions/f-116-external-identity-and-sessions.md), [F-117](experience-additions/f-117-future-browser-access.md), [F-118](experience-additions/f-118-scheduled-report-delivery.md), [F-119](experience-additions/f-119-identity-breach-alerts.md) | Add consented credit monitoring, user-owned encrypted file sync, external identities and sessions, conditional browser access, scheduled reports, and optional identity breach alerts. |
| Provider financial actions | [F-130](provider-actions/f-130-provider-payment-handoff.md), [F-131](provider-actions/f-131-provider-autopayment-mandates.md), [F-132](provider-actions/f-132-provider-card-merchant-controls.md), [F-133](provider-actions/f-133-provider-dispute-refund-handoff.md) | Plan confirmed payment/exchange handoffs, autopayment mandates, card/merchant controls, disputes and refunds. These remain conditional future scope. |

## Clarified current scope

- F-007: distinguish ISO fiat codes from digital-asset identifiers and precision;
  store source and rate provenance without implying trading or custody.
- F-023: describe bank and spreadsheet formats with explicit parsing, mapping,
  validation, and review. A listed format remains a planned parser contract.
- F-022/F-025/F-026: review overlapping bank captures and account transfers;
  describe structured exports, long export jobs, and optional PDF category totals.
- F-031/F-040: distinguish envelope income basis from actual funding, and
  describe dated goal contributions and completed-goal history.
- F-034: explain the safe spending estimate after bills, debt payments, savings,
  and other commitments; avoid deducting the same obligation twice.
- Existing capture, reports, savings, debts, service lifecycle, private books,
  sync, accessibility, and commercial access retain their owners. Their missing
  cross-feature behavior is documented as journeys, not duplicate features.

## Missing end-to-end paths

The [journey registry](../journeys/README.md) now joins entry and correction,
reviewed capture, import and export, connection lifecycle, funding and rollover,
recurrence and installments, goals and investments, debt and card repayment,
reports and AI, trips and shared bills, service lifecycle and provider requests,
first use and recovery, collaboration, privacy, accessible use, paid access,
system surfaces, and conditional provider actions.

Each journey includes recovery after denied access, missing data, invalid input,
duplicates, unavailable services, stale results, expired rights, or unknown
external outcomes as relevant. Its result must identify whether money is only
planned, assigned, recorded, valued, or confirmed by an external provider.

## Boundaries before implementation

Direct financial-data access is read-only scope. Tracking a transfer does not
move money. A recurrence rule does not create a provider mandate. Blocking a
charge does not end a contract. A cancellation or dispute request does not prove
success. A forecast or credit indicator is not lender approval or a guaranteed
return. Conditional provider routes require a selected eligible provider and
separate authority; browser and Apple companion paths remain future scope.

Use the approved product/domain/data/security defaults with a spec update
in `docs/specs/`. Prove conditional provider access, financial authority and protected
transport before activation. Determine the final release subset from acceptance. No target, dependency, service, or payment route
is enabled by this catalog update.

The [planned spending family](../planned-spending/README.md) extends the wishlist,
goal, and travel scope through a dedicated purchase/expense screen and complete
funding, scenario, milestone, and actual-payment paths.

The [Shortcuts automation family](../automation/README.md) adds typed composition,
current iOS 27 source routes, system context/storage, protected execution, and finance
workflow paths. Existing capture owners retain their source limitations.

The [purchase decisions family](../purchase-decisions/README.md) adds the
check, wait, decision, review, commitment, and challenge scope before and after
a payment. It reuses budgets, goals, plans, reminders, and Shortcuts routes, so
it adds no money concept: a wait or a commitment cannot block a payment, and a
not-spent amount is an estimate.
