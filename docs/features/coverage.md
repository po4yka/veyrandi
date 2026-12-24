# Functional coverage map

The [product decision baseline](../product-decisions.md) establishes the complete
200-feature target, the languages of F-083 and iPhone/iPad first release, local-first stages and
mandatory E2EE for later sync. All routes use device, iCloud or supported direct
user connections; no application backend. Conditional features retain their IDs
but require provider/security/rights evidence before activation. The
[domain model](../domain-model.md) and [data model](../data-model.md) define their
shared business and persistence contracts.

This map groups the catalog by user workflow. Feature descriptions own
the detailed scope; this page provides a concise completeness check and links.
The status line of each feature gives its state. The check covers the locally studied functionality
and design options, including future companion ideas. It is not runtime evidence.
The domain/data contracts resolve delegated financial defaults; provider access
and source-specific evidence remain explicit activation gates.
The [journey registry](../journeys/README.md) contains complete paths and recovery.
The [gap review](gap-review.md) records additions to the prior catalog.

| Workflow | Covered detail | Owning features |
| --- | --- | --- |
| Ledger and balances | Expense, income, transfers, fees, corrections, duplication, batch actions, exact dates, future plans, negative and opening balances, reconciliation. | [F-001](records/f-001-manual-transactions.md), [F-002](records/f-002-transfers-and-fees.md), [F-003](records/f-003-transaction-changes.md), [F-004](records/f-004-dates-and-planned-records.md), [F-005](records/f-005-accounts.md), [F-006](records/f-006-opening-balances-and-reconciliation.md) |
| Currencies and classification | Original and converted amounts, historical versus current rates, freshness, manual rates, converter, travel defaults, category hierarchy, tags, payees, merchant rules, suggestions, templates. | [F-007](records/f-007-currencies-and-rates.md), [F-008](records/f-008-currency-converter.md), [F-009](records/f-009-categories-and-groups.md), [F-010](records/f-010-tags-payees-and-merchants.md), [F-011](records/f-011-classification-rules.md), [F-012](records/f-012-templates-and-entry-defaults.md) |
| Find and inspect records | Period browsing, filters, calendar records, recent searches, source details, optional system indexing. | [F-013](records/f-013-ledger-search-and-navigation.md), [F-047](planning/f-047-reports-filters-drilldown.md), [F-085](experience/f-085-system-entry-search.md) |
| Assisted input | Multi-item voice/text drafts, recurrence interpretation, per-item review, receipts, screenshots, invoices, statements, photos, location, selected share-sheet content. | [F-014](records/f-014-voice-and-text-drafts.md), [F-015](records/f-015-receipt-image-extraction.md), [F-016](records/f-016-document-extraction.md), [F-017](records/f-017-attachments-and-location.md), [F-018](records/f-018-share-sheet-capture.md) |
| Event capture | Wallet transaction and notification routes, bank notifications where eligible, field mappings, prompted or fixed categories, destinations, setup checks, duplicate review, missing-event reconciliation. | [F-019](records/f-019-apple-pay-capture.md), [F-020](records/f-020-notification-capture.md), [F-021](records/f-021-shortcuts-entry-actions.md), [F-022](records/f-022-capture-review-and-reconciliation.md), [F-068](experience/f-068-setup-guides.md), [F-085](experience/f-085-system-entry-search.md) |
| Data portability | Column and date/number mapping, new entities, rate validation, paired duplicates, partial rows, recoverable batch, machine-readable export, text copies, PDF receipts and statements. | [F-023](records/f-023-file-import-mapping.md), [F-024](records/f-024-file-import-review.md), [F-025](records/f-025-ledger-export.md), [F-026](records/f-026-pdf-receipts-and-statements.md), [F-074](experience/f-074-backup-restore.md) |
| Budgets and availability | Daily through annual and custom cycles, rollover, category envelopes/groups, assignments, remaining amounts, exclusions, savings treatment, irregular income, split paychecks, forecasts, daily allowance, threshold alerts. | [F-030](planning/f-030-budget-cycles-rollover.md), [F-031](planning/f-031-category-envelopes-groups.md), [F-032](planning/f-032-budget-inclusion-rules.md), [F-033](planning/f-033-income-paycheck-plans.md), [F-034](planning/f-034-forecast-daily-allowance.md), [F-035](planning/f-035-budget-threshold-alerts.md) |
| Repeated obligations | Custom intervals and weekdays, start/end, variable amounts, pause/resume, early payment, skip/postpone, catch-up, automatic or approved posting, paid-to-date history, installments. | [F-036](planning/f-036-recurring-variable-bills.md), [F-037](planning/f-037-recurrence-processing-history.md), [F-038](planning/f-038-installment-plans.md), [F-039](planning/f-039-upcoming-calendar-reminders.md) |
| Savings and investments | Goal photos/currencies, starting values, contributions, withdrawals, budget and net-worth links, trade quantities/fees, manual asset prices, asset photos, allocation and stale valuations. | [F-040](planning/f-040-savings-goals.md), [F-041](planning/f-041-investment-trades-shares.md), [F-042](planning/f-042-investment-valuation-allocation.md) |
| Assets and credit | Net worth, account exclusions, asset/liability trends, personal debts, partial repayments, credit cards, manual credit score, deposit interest estimates. | [F-043](planning/f-043-net-worth-assets-liabilities.md), [F-044](planning/f-044-debts-repayments.md), [F-045](planning/f-045-credit-card-planning.md), [F-046](planning/f-046-deposit-interest.md) |
| Financial analysis | Filters/drill-down, cash flow, category rings/ranks, trends/averages, annual stacked bars, Sankey, heatmaps, saving rate, all-time comparison, year review, financial progress indicator. | [F-047](planning/f-047-reports-filters-drilldown.md), [F-048](planning/f-048-charts-heatmaps-money-flow.md), [F-049](planning/f-049-period-comparison-year-review.md) |
| AI functions | Input interpretation, document extraction, classification suggestions, editable allocation, contextual chart explanation, financial questions, consent and processing limits. | [F-011](records/f-011-classification-rules.md), [F-014](records/f-014-voice-and-text-drafts.md), [F-015](records/f-015-receipt-image-extraction.md), [F-016](records/f-016-document-extraction.md), [F-050](planning/f-050-ai-budget-allocation.md), [F-051](planning/f-051-ai-financial-analysis.md), [F-076](experience/f-076-ai-consent-usage.md) |
| Task-specific finance | Planned/active/past trips, travel budgets and currency, holidays, spend maps/merchant visits, jobs/shifts/pay/work-hours, groceries, splits/settlement, habits, weekend plans, wishlists/warranties. | [F-052](planning/f-052-trip-budget-currency.md), [F-053](planning/f-053-spending-maps-merchant-visits.md), [F-054](planning/f-054-jobs-shifts-pay.md), [F-056](planning/f-056-grocery-list-running-total.md), [F-057](planning/f-057-split-bills-settlement.md), [F-058](planning/f-058-habit-weekend-savings.md), [F-059](planning/f-059-wishlists-warranties.md) |
| Subscription lifecycle | Subscriptions/memberships/bills, trials, prepaid/fixed terms, custom lengths, start charging/renew/access-end, cancellation tracking, archives, effective prices, templates/logos/payment methods. | [F-060](experience/f-060-subscription-records.md), [F-061](experience/f-061-service-lifecycle.md), [F-062](experience/f-062-service-history.md), [F-063](experience/f-063-service-templates.md) |
| Recurring-cost decisions | Normalized average versus due versus paid costs, currency estimates, grouped totals, active counts, search/sort, upcoming timeline/calendar, large/annual-charge attention, multiple reminders, daily logging reminder. | [F-064](experience/f-064-service-cost-views.md), [F-065](experience/f-065-upcoming-events.md), [F-066](experience/f-066-reminder-controls.md) |
| First use and optional setup | Local guest flow, optional budget/cloud setup, account linking and recovery, assisted service setup, eligible hardware/OS, integration troubleshooting, manual alternatives. | [F-060](experience/f-060-subscription-records.md), [F-067](experience/f-067-onboarding-guest.md), [F-068](experience/f-068-setup-guides.md), [F-089](experience/f-089-permissions-service-status.md) |
| Ownership and collaboration | Isolated spaces, selected shared books, invitations, roles, members, leave/remove/revoke, owner expiry/quotas, private books, queued edits after access changes. | [F-069](experience/f-069-private-spaces.md), [F-070](experience/f-070-shared-books.md), [F-071](experience/f-071-shared-access-boundaries.md) |
| Persistence and recovery | Offline save/relaunch, optional sync, pending work, background limits, capacity/conflicts, snapshots/restore preview, scoped local/cloud deletion, export coverage. | [F-025](records/f-025-ledger-export.md), [F-072](experience/f-072-local-record-storage.md), [F-073](experience/f-073-sync-status-recovery.md), [F-074](experience/f-074-backup-restore.md), [F-075](experience/f-075-scoped-data-deletion.md) |
| Privacy and trust | AI data paths/retention/quotas, biometric and numeric fallback options, blurred amounts, locked previews, optional diagnostics, permission and external-service status. | [F-076](experience/f-076-ai-consent-usage.md), [F-077](experience/f-077-private-display-lock.md), [F-078](experience/f-078-optional-diagnostics.md), [F-089](experience/f-089-permissions-service-status.md) |
| Presentation and navigation | Dashboard blocks, named primary figures, gauges/bars/pills/lists/grids/carousels, photos/colors/fonts/mono/icons (no gradients, DESIGN.md §1), card styles, portfolio views, hub shortcuts, gestures, pickers/keypads, haptics. | [F-012](records/f-012-templates-and-entry-defaults.md), [F-079](experience/f-079-dashboard-blocks.md), [F-080](experience/f-080-appearance-options.md), [F-081](experience/f-081-navigation-quick-actions.md) |
| Accessible and regional use | Large text, spoken labels, chart/table alternatives, contrast, non-color status, Reduce Motion, keyboard/focus, adaptive layouts, languages, week start, ISO currency labels, timezone. | [F-082](experience/f-082-accessible-adaptive-ui.md), [F-083](experience/f-083-locale-calendar-currency.md) |
| Apple system surfaces | Home/Lock widgets, shortcuts and Siri entry/queries, Control Center, Action Button, Back Tap, app-icon actions, Spotlight, focused Live Activities and Dynamic Island presentation. | [F-021](records/f-021-shortcuts-entry-actions.md), [F-052](planning/f-052-trip-budget-currency.md), [F-056](planning/f-056-grocery-list-running-total.md), [F-058](planning/f-058-habit-weekend-savings.md), [F-084](experience/f-084-home-lock-widgets.md), [F-085](experience/f-085-system-entry-search.md) |
| Companion platforms | The [Mac screen comparison](experience/f-087-mac-companion.md#screen-comparison) maps the desktop controls to iPhone. The native Mac app provides the five destinations, record entry, capture from files and text, selection commands, Review, Settings, the menu bar summary, desktop widgets, Shortcuts, Spotlight for sections, trip budgets and settlements, spending plans, purchase checks, waiting lists, currency conversion, shopping lists, weekend budgets, habits, owned items, shifts, work comparisons, a local life-time profile, encrypted backup and private restore, on-device analysis and optional personal book sync. F-087 lists the supported workflows. Watch entry and complications remain planned. | [F-082](experience/f-082-accessible-adaptive-ui.md), [F-086](experience/f-086-watch-companion.md), [F-087](experience/f-087-mac-companion.md) |
| Commercial access | Free/paid rights, subscription/prepaid/lifetime/support purchase options, localized terms, trials, restore, refunds/expiry, usage quotas, Family Sharing separate from finance-data sharing. | [F-071](experience/f-071-shared-access-boundaries.md), [F-076](experience/f-076-ai-consent-usage.md), [F-088](experience/f-088-purchases-entitlements.md) |
| Connected financial data | Bank coverage and consent, reconnect/revoke, history continuity, source freshness, pending-to-settled review and matching. F-019/F-020 only describe eligible event capture. | [F-090](connections/f-090-read-only-account-connections.md), [F-091](connections/f-091-connection-lifecycle-and-history.md), [F-092](connections/f-092-bank-feed-review-and-settlement.md) |
| Transaction classification and integration | A transaction split differs from participants in a bill. Add explicit personal API authority and spreadsheet destinations beyond portable file export. | [F-093](connections/f-093-transaction-category-splits.md), [F-094](connections/f-094-personal-data-api.md), [F-095](connections/f-095-spreadsheet-export-destinations.md) |
| Funding actual money | Cash-backed assignments, traceable overspending cover, category funding targets and retention age differ from expected pay and period limits. | [F-100](planning-additions/f-100-cash-backed-funding.md), [F-101](planning-additions/f-101-budget-reallocation.md), [F-102](planning-additions/f-102-category-funding-targets.md), [F-103](planning-additions/f-103-cash-retention-age.md) |
| Repayment and growth models | Compare debt payoff schedules, reserve cash for card repayment, and show capital-growth assumptions separately from actual debt, deposits and holdings. | [F-104](planning-additions/f-104-debt-payoff-scenarios.md), [F-105](planning-additions/f-105-credit-card-reserves.md), [F-106](planning-additions/f-106-capital-growth-scenarios.md) |
| Service discovery and action | Find and review recurring candidates; detect amount or recurrence changes; request cancellation or bill negotiation with explicit authorization and outcomes. | [F-110](experience-additions/f-110-ledger-subscription-discovery.md), [F-111](experience-additions/f-111-recurring-charge-review.md), [F-112](experience-additions/f-112-external-cancellation-assistance.md), [F-113](experience-additions/f-113-bill-negotiation-requests.md) |
| Credit, security and access | Add consented credit monitoring, user-owned encrypted file sync, external identities and sessions, conditional browser access, scheduled reports, and optional identity breach alerts. | [F-114](experience-additions/f-114-credit-monitoring.md), [F-115](experience-additions/f-115-user-owned-encrypted-file-sync.md), [F-116](experience-additions/f-116-external-identity-and-sessions.md), [F-117](experience-additions/f-117-future-browser-access.md), [F-118](experience-additions/f-118-scheduled-report-delivery.md), [F-119](experience-additions/f-119-identity-breach-alerts.md) |
| Provider financial actions | Plan confirmed payment/exchange handoffs, autopayment mandates, card/merchant controls, disputes and refunds. These remain conditional future scope. | [F-130](provider-actions/f-130-provider-payment-handoff.md), [F-131](provider-actions/f-131-provider-autopayment-mandates.md), [F-132](provider-actions/f-132-provider-card-merchant-controls.md), [F-133](provider-actions/f-133-provider-dispute-refund-handoff.md) |
| Income, wealth, and population facts | Compatible country/world distributions, defined profile and unit, bounded ranks/counts, covered populations. | [F-140](../features/insights/f-140-comparison-profile-and-basis.md), [F-141](../features/insights/f-141-income-distribution-position.md), [F-142](../features/insights/f-142-net-wealth-distribution-position.md), [F-143](../features/insights/f-143-population-reach-and-cohorts.md) |
| Purchase time and purchasing-power context | Actual versus planned costs, work/salary/saving equivalents, recurring assumptions, basket/index context. | [F-144](../features/insights/f-144-purchase-wage-equivalents.md), [F-145](../features/insights/f-145-savings-time-equivalents.md), [F-146](../features/insights/f-146-cumulative-cost-scenarios.md), [F-147](../features/insights/f-147-published-cost-context.md) |
| Personal fact experience | Inspect formulas, save/revisit, optional summaries, privacy controls, share preview and invalidation. | [F-148](../features/insights/f-148-personal-fact-feed.md), [F-149](../features/insights/f-149-fact-privacy-controls.md) |
| Open statistical data lifecycle | Source terms, access contracts, retrieval/cache/update, normalization, provenance, revisions, uncertainty and unavailable results. | [F-150](../features/insights/f-150-statistical-source-contracts.md), [F-151](../features/insights/f-151-statistical-data-retrieval.md), [F-152](../features/insights/f-152-statistical-comparability.md), [F-153](../features/insights/f-153-statistical-provenance-and-availability.md) |

| Whole-data AI analysis | Authorized cross-domain snapshots, conversation, trends, reviewable suggestions, evidence selection, numeric validation, history and optional periodic reviews. | [F-160](ai/f-160-provider-selection.md), [F-161](ai/f-161-analysis-scope-coverage.md), [F-162](ai/f-162-financial-conversation.md), [F-163](ai/f-163-analysis-insights-suggestions.md), [F-164](ai/f-164-retrieval-context.md), [F-165](ai/f-165-grounded-output-quality.md), [F-166](ai/f-166-run-history-control.md), [F-167](ai/f-167-periodic-reviews.md) |

| Apple AI paths | Local model readiness, sessions, guided output and read-only tools, context budgets; separate conditional Apple cloud route. | [F-180](ai/f-180-apple-on-device-model-readiness.md), [F-181](ai/f-181-apple-local-analysis-sessions.md), [F-182](ai/f-182-apple-guided-output-and-tools.md), [F-183](ai/f-183-apple-local-context-and-chunk-budgets.md), [F-188](ai/f-188-conditional-apple-private-cloud-compute.md) |

| ChatGPT plan connection | Application/native eligibility, separate identity and inference permission, sessions, preview capabilities, shared allowance and explicit alternatives. | [F-184](ai/f-184-chatgpt-plan-eligibility.md), [F-185](ai/f-185-chatgpt-authorization-sessions.md), [F-186](ai/f-186-chatgpt-plan-inference-usage.md), [F-187](ai/f-187-chatgpt-unavailable-alternatives.md) |

| User-owned API connections | Key profiles, OpenAI and Anthropic direct adapters, OpenRouter routing, capability differences, retention, prices, cancellation and ambiguous retries. | [F-190](ai/f-190-secure-byok-profiles.md), [F-191](ai/f-191-openai-direct-analysis.md), [F-192](ai/f-192-anthropic-direct-analysis.md), [F-193](ai/f-193-openrouter-route-policy.md), [F-194](ai/f-194-model-capability-contracts.md), [F-195](ai/f-195-provider-usage-cost-recovery.md) |

| Planned purchase and expense screen | Dedicated views, intended items and events, components, dates, manual estimates and revisions. | [F-200](planned-spending/f-200-plans-screen.md), [F-201](planned-spending/f-201-purchase-details.md), [F-202](planned-spending/f-202-event-expenses.md), [F-203](planned-spending/f-203-cost-estimates.md) |

| Plan funding and completion | Shared assignments, cash-flow scenarios, milestones, pause/cancel, actual/refund links, variants and earnings equivalents. | [F-204](planned-spending/f-204-plan-funding.md), [F-205](planned-spending/f-205-plan-scenarios.md), [F-206](planned-spending/f-206-plan-lifecycle.md), [F-207](planned-spending/f-207-plan-actuals.md), [F-208](planned-spending/f-208-plan-comparison.md) |

| Typed finance actions and composition | Explicit parameters/results, scoped exact reads, stable finance entities, batches, replay and current permissions. | [F-220](automation/f-220-action-contracts.md), [F-221](automation/f-221-query-actions.md), [F-222](automation/f-222-finance-entities.md), [F-223](automation/f-223-composition-replay.md) |

| Finance automation routes and setup | Profiles, user-forwarded communications and visuals, minimal storage, shared/synced rebinding and conditional widget launcher. | [F-224](automation/f-224-automation-profiles.md), [F-225](automation/f-225-message-email-capture.md), [F-226](automation/f-226-visual-text-capture.md), [F-227](automation/f-227-shortcut-storage.md), [F-228](automation/f-228-automation-rebinding.md), [F-229](automation/f-229-system-shortcut-widget.md) |

| Protected automation and finance workflows | Modes/processes, lock policy, cancellation/undo, read-only snippets, intelligent/contextual recipes, plans/obligations and export. | [F-230](automation/f-230-protected-execution.md), [F-231](automation/f-231-action-lifecycle.md), [F-232](automation/f-232-action-review.md), [F-233](automation/f-233-intelligent-shortcuts.md), [F-234](automation/f-234-context-recipes.md), [F-235](automation/f-235-planning-actions.md), [F-236](automation/f-236-report-export-actions.md), [F-237](automation/f-237-shortcut-url-handoff.md) |

| Extensible source access | Bundled registration, eligibility, read rights, selected accounts and trusted transport. | [F-240](connectors/f-240-catalog-capabilities.md), [F-241](connectors/f-241-contract-registry.md), [F-242](connectors/f-242-authorization.md), [F-243](connectors/f-243-account-binding.md), [F-250](connectors/f-250-transport-privacy.md) |
| Financial feed ingestion | Bank balance semantics, exact exchange activity, paged backfill, correction review and truthful health. | [F-244](connectors/f-244-bank-evidence.md), [F-245](connectors/f-245-exchange-datasets.md), [F-246](connectors/f-246-sync-backfill.md), [F-247](connectors/f-247-correction-review.md), [F-248](connectors/f-248-health-recovery.md) |
| Connector lifecycle and contribution | Pause/revocation, retention, tested repository adapters, availability and retirement. | [F-249](connectors/f-249-revocation-retention.md), [F-251](connectors/f-251-contributor-kit.md), [F-252](connectors/f-252-availability-retirement.md) |
| Purchase check and wait | Budget, allowance, goal, work-hour, and recent-spending facts before payment; price-based waits with reasons and desire ratings; bought, skipped, and waiting outcomes; not-spent estimates. | [F-260](purchase-decisions/f-260-purchase-check.md), [F-261](purchase-decisions/f-261-waiting-period-reflection.md), [F-262](purchase-decisions/f-262-decision-outcomes.md) |
| Purchase review and patterns | "Worth it?" reviews, return windows and reminders, personal patterns with a minimum sample. | [F-263](purchase-decisions/f-263-purchase-review-return-windows.md), [F-264](purchase-decisions/f-264-purchase-patterns.md) |
| Spending commitments and challenges | User rules that become stricter at once and less strict after a delay; no-spend and capped periods evaluated from actuals. | [F-265](purchase-decisions/f-265-spending-commitments.md), [F-266](purchase-decisions/f-266-no-spend-challenges.md) |
| Purchase decision routes and financing | Check action in Shortcuts and Siri, "App is opened" automation, payment tap feedback, installment and pay-later cost check. | [F-267](purchase-decisions/f-267-purchase-check-shortcuts.md), [F-268](purchase-decisions/f-268-payment-tap-feedback.md), [F-269](purchase-decisions/f-269-financing-cost-check.md) |

## Ownership boundaries

- F-012 owns reusable transaction data and defaults. F-081 owns navigation to those actions.
- F-021 owns the transaction action contract. F-085 owns system discovery, queries,
  and indexing; it reuses transaction actions rather than defining another ledger.
- F-036 and F-037 own recurrence rules and posting. F-061 owns service lifecycle
  events. F-039 owns the combined planned-income/expense view; F-065 owns service
  event presentation. F-066 owns common notification controls used by both.
- F-025 owns portable exports; F-026 owns readable PDF output; F-074 owns complete
  declared snapshots and reviewed restoration.
- F-069 owns container isolation; F-070 owns collaboration authority; F-073 owns
  delivery and conflicts; F-088 owns purchase rights.
- F-007 owns shared currency provenance. F-064 owns subscription aggregation;
  F-042 owns portfolio valuation. Neither changes historical ledger values.

- F-140–F-143 own population comparison; F-144–F-147 own cost context. F-148/F-149
  own fact presentation and privacy. F-150–F-153 own public-source lifecycle.
  Their [calculation rules](../insights/calculation-rules.md) keep income, wealth,
  consumption, working time, and saving time separate.

- F-160–F-167 own shared AI scope, explanation, evidence, and run controls.
  F-180–F-188 and F-190–F-195 own provider-specific eligibility and adapters.
  F-051/F-076 retain contextual explanation and common consent; F-148 retains
  deterministic facts. See the [AI overview](../ai/README.md).

- F-200–F-208 own the dedicated purchase/expense planning experience. F-059
  retains wishlist/warranty evidence, F-040 savings contributions, F-100–F-102
  funding, F-004/F-038/F-039 obligations, and F-052 trips. Shared links keep
  assignments and actual records counted once; see [planned spending](../planned-spending/README.md).

- F-220–F-237 own typed Shortcuts composition and route policies. F-019/F-020
  retain Wallet/notification capture, F-021 ledger actions, F-022 reconciliation,
  F-068 setup, and F-084/F-085 widgets/discovery. See [automation](../automation/README.md);
  system triggers and app actions have separate authority and coverage.

- F-240–F-252 own the extensible connector host, source contracts and contributor
  path. F-090–F-092 retain connection experience and settlement; existing import,
  account, trade and privacy owners remain authoritative. See [connectors](../connectors/README.md).

- F-260–F-269 own waits, purchase checks, decisions, not-spent estimates, reviews,
  return windows, patterns, commitments, challenges, the check action, tap feedback,
  and the financing check. F-059 retains the wishlist record, F-058 habit targets
  and the weekend window, and F-207 plan-to-actual links. See
  [purchase decisions](../purchase-decisions/README.md).

## Contracts and gates before a feature change

Use the approved local-stage and domain/data/security defaults. Specify the
changed public boundary and prove provider, OS, role-enforcement, statistical
and funded-service eligibility before activating conditional routes. The final
release subset follows observed acceptance. Visual variants can share
one underlying contract. Direct bank access, trading, payment execution, provider
cancellation, and tax filing are not implied by tracking or capture features.
F-090–F-092 separately plan read-only connections. F-112/F-113 and F-130–F-133
separately plan conditional provider requests and actions. They need provider
eligibility, authority, and confirmed outcomes before implementation.
