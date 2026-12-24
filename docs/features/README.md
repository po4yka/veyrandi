# Feature registry

The [product decision baseline](../product-decisions.md) establishes the complete
200-feature target, the languages of F-083 and iPhone/iPad first release, local-first stages and
mandatory E2EE for later sync. All routes use device, iCloud or supported direct
user connections; no application backend. Conditional features retain their IDs
but require provider/security/rights evidence before activation. The
[domain model](../domain-model.md) and [data model](../data-model.md) define their
shared business and persistence contracts.

Veyrandi feature catalog: 200 features. Updated 2026-12-24.

The catalog records the target scope. The status line of each feature
description has one of these values:

- **In the app.** A person can reach at least a part of the feature in the app.
  The [living specs](../development-workflow.md) own the exact built behavior, and the
  [backlog](../backlog.md) lists the open parts.
- **Rules only.** Business rules or services exist, but no screen and no action
  uses them.
- **Planned.** No implementation exists.

A status is not a claim that each scope item is complete.

Each feature has one stable ID and one description. Gaps between ID ranges are
reserved; do not renumber existing IDs. Estimates and the final first-release
subset are not set. The [delivery plan](../architecture/delivery-plan.md) defines
staged implementation. F-087 documents the native Mac development app.

Use the tables to find a feature. Each description gives its purpose, scope,
observable acceptance checks, dependencies, selected defaults, and feasibility
gates. Related controls
share a feature so the catalog stays concise. The [coverage map](coverage.md)
connects user workflows to feature IDs. The [product brief](../product-brief.md)
sets the product boundaries. The [journey registry](../journeys/README.md)
connects these features into complete paths. The [gap review](gap-review.md)
explains the additions and clarified scope.

## Shared rules

- Store money as decimal values or explicit minor units with an ISO currency code.
  Define rounding, date/timezone, original currency, and rate provenance. Never
  silently use a rate of 1 between different currencies.
- Keep actual transactions, expected income, budget assignments, savings transfers,
  investment valuations, debt balances, and subscription events distinct. Label
  every total with its scope, period, currency, and calculation basis.
- A due event does not prove payment. Match scheduled items and imported captures
  before creating another ledger record. Mark manual estimates clearly.
- AI produces reviewable drafts or derived explanations. Show the period and
  inputs. Keep consent, data minimization, cancellation, timeout, and failure
  controls at each data boundary. AI cannot independently change the ledger or
  start a financial transaction.
- Cover empty data, invalid input, denied permissions, offline operation, stale
  rates, failed processing, quota limits, sync conflicts, duplicates, and expired
  access in the feature's implementation specification.
- Use native navigation and visible controls. Support Dynamic Type, VoiceOver,
  sufficient contrast, text alternatives to charts, non-color status cues,
  keyboard focus, and Reduce Motion. Custom styles preserve these controls.
- Private local use is the baseline. Optional sharing, sync, AI, brand lookup,
  currency services, and diagnostics have separate disclosures and controls.
  Data sharing and purchase sharing are separate rights.
- File import is a user data flow. Before confirmed App Store publication, do not
  add database migrations or backward compatibility layers. Preserve user data
  and require explicit review for scoped restore or deletion.

## From catalog to implementation

Select one bounded flow using the approved product/domain defaults. Update the spec
in `docs/specs/` using the [development workflow](../development-workflow.md),
then implement and test that flow. The acceptance bullets here are planning
checks; they do not replace detailed scenarios, public test boundaries, or
observed runtime validation. Provider access, external dependencies, commercial
terms, deterministic posting policies and remote enforcement of shared roles
need concrete evidence before activation.

## Records and capture

| ID | Feature | Outcome |
| --- | --- | --- |
| F-001 | [Manual expense and income entry](records/f-001-manual-transactions.md) | Record money spent or received with enough detail to check balances and reports. |
| F-002 | [Account transfers and fees](records/f-002-transfers-and-fees.md) | Record movement between personal accounts without counting the principal as new income or spending. |
| F-003 | [Transaction changes and batch actions](records/f-003-transaction-changes.md) | Correct records and reuse common purchases without losing control of the resulting balance changes. |
| F-004 | [Exact dates and planned records](records/f-004-dates-and-planned-records.md) | Keep the time of an actual transaction separate from a future intention. |
| F-005 | [Accounts and account types](records/f-005-accounts.md) | Organize records by the account that holds or owes money. |
| F-006 | [Opening balances and balance reconciliation](records/f-006-opening-balances-and-reconciliation.md) | Start tracking from a known balance and compare recorded movement with an external statement. |
| F-007 | [Currencies and exchange rates](records/f-007-currencies-and-rates.md) | Keep original monetary values and explain every conversion. |
| F-008 | [Currency converter and travel defaults](records/f-008-currency-converter.md) | Check a conversion before spending and reduce repeated currency selection during travel. |
| F-009 | [Categories, subcategories, and groups](records/f-009-categories-and-groups.md) | Give each record a useful classification without forcing the user to build a large taxonomy first. |
| F-010 | [Tags, payees, and merchant names](records/f-010-tags-payees-and-merchants.md) | Add meaning that a single category cannot express. |
| F-011 | [Classification rules and suggestions](records/f-011-classification-rules.md) | Reduce repeated categorization while keeping the result inspectable. |
| F-012 | [Templates and entry defaults](records/f-012-templates-and-entry-defaults.md) | Make frequent records quick to enter while keeping important fields visible. |
| F-013 | [Ledger search and navigation](records/f-013-ledger-search-and-navigation.md) | Find a record, inspect its context, and select records for review. |
| F-014 | [Voice and text transaction drafts](records/f-014-voice-and-text-drafts.md) | Turn a spoken or typed sentence into records that the user can inspect. |
| F-015 | [Receipt image extraction](records/f-015-receipt-image-extraction.md) | Create an expense draft from a receipt image while keeping the original evidence available for comparison. |
| F-016 | [Invoice and statement document extraction](records/f-016-document-extraction.md) | Convert selected document content into reviewable finance records. |
| F-017 | [Transaction attachments and location](records/f-017-attachments-and-location.md) | Keep supporting context with a record so the user can verify it later. |
| F-018 | [Share sheet capture](records/f-018-share-sheet-capture.md) | Start a transaction draft from selected content in another app. |
| F-019 | [Apple Pay capture setup](records/f-019-apple-pay-capture.md) | Assist entry from eligible Wallet transaction events while showing the limits of that route. |
| F-020 | [Wallet and bank notification capture](records/f-020-notification-capture.md) | Plan capture from eligible financial notifications where system access allows it. |
| F-021 | [Shortcuts and system entry actions](records/f-021-shortcuts-entry-actions.md) | Make one transaction task available through system entry surfaces without changing its validation rules. |
| F-022 | [Capture review and reconciliation](records/f-022-capture-review-and-reconciliation.md) | Make automatic and assisted entry trustworthy through visible review. |
| F-023 | [File import mapping and validation](records/f-023-file-import-mapping.md) | Bring user-selected records into the current ledger through an inspectable mapping flow. |
| F-024 | [File import review and commit](records/f-024-file-import-review.md) | Let the user accept a checked import and understand partial success. |
| F-025 | [Ledger export and portable copies](records/f-025-ledger-export.md) | Give the user a direct copy of selected financial records without a support request. |
| F-026 | [PDF receipts and statements](records/f-026-pdf-receipts-and-statements.md) | Produce readable transaction evidence and period statements from the ledger. |

## Planning and financial tools

| ID | Feature | Outcome |
| --- | --- | --- |
| F-030 | [Budget cycles and rollover](planning/f-030-budget-cycles-rollover.md) | Plan spending over a period that matches the user's routine, with a clear start, end, and carry-forward rule. |
| F-031 | [Category envelopes and groups](planning/f-031-category-envelopes-groups.md) | Give spending categories visible limits while allowing the user to review related categories as one group. |
| F-032 | [Budget inclusion and allocation rules](planning/f-032-budget-inclusion-rules.md) | Explain which records affect spending capacity so transfers, savings, and excluded records do not distort the budget. |
| F-033 | [Income plans and split paychecks](planning/f-033-income-paycheck-plans.md) | Plan spending around expected earnings while preserving the difference between promised income and money already received. |
| F-034 | [Forecast and daily allowance](planning/f-034-forecast-daily-allowance.md) | Estimate future spending capacity from stated assumptions so the user can adjust before the period ends. |
| F-035 | [Budget thresholds and spending alerts](planning/f-035-budget-threshold-alerts.md) | Warn when recorded spending or a stated forecast crosses a selected limit, with enough context to understand the warning. |
| F-036 | [Recurring rules and variable bills](planning/f-036-recurring-variable-bills.md) | Describe repeating expenses or income as rules that produce planned occurrences, with explicit changes for variable amounts. |
| F-037 | [Recurrence processing and history](planning/f-037-recurrence-processing-history.md) | Turn due occurrences into explicit recorded events under a selected posting policy, with recoverable status and traceable history. |
| F-038 | [Installment plans](planning/f-038-installment-plans.md) | Spread a planned purchase into dated obligations while keeping its full cost and confirmed payments visible. |
| F-039 | [Upcoming calendar and reminders](planning/f-039-upcoming-calendar-reminders.md) | Make dated obligations easy to inspect without treating a scheduled event as an observed payment. |
| F-040 | [Savings goals and contributions](planning/f-040-savings-goals.md) | Track progress toward a named savings goal without confusing money moved between accounts with an expense or a gain. |
| F-041 | [Investment trades and share holdings](planning/f-041-investment-trades-shares.md) | Record investment activity with exact quantities and transaction provenance while keeping contributions separate from market changes. |
| F-042 | [Investment valuation and allocation](planning/f-042-investment-valuation-allocation.md) | Show the estimated value and composition of holdings with explicit price dates and sources. |
| F-043 | [Net worth, assets, and liabilities](planning/f-043-net-worth-assets-liabilities.md) | Combine included assets and obligations into an explainable estimate that remains distinct from spending capacity. |
| F-044 | [Debts and repayments](planning/f-044-debts-repayments.md) | Track personal obligations and receivables with partial settlements and a clear remaining amount. |
| F-045 | [Credit cards and manual credit indicators](planning/f-045-credit-card-planning.md) | Represent card obligations and repayments clearly, with optional user-entered credit information that has no implied lender authority. |
| F-046 | [Deposit interest estimates](planning/f-046-deposit-interest.md) | Explain interest on a user-recorded deposit without treating an estimate as a bank-confirmed payment. |
| F-047 | [Reports, filters, and drill-down](planning/f-047-reports-filters-drilldown.md) | Let the user trace a reported total back to the exact records and inclusion rules that produced it. |
| F-048 | [Charts, heatmaps, and money flow](planning/f-048-charts-heatmaps-money-flow.md) | Use several visual forms to answer different financial questions while keeping exact amounts available in text. |
| F-049 | [Period comparison and year review](planning/f-049-period-comparison-year-review.md) | Explain change across time with comparable periods and a review that names its evidence and calculation rules. |
| F-050 | [AI budget allocation suggestions](planning/f-050-ai-budget-allocation.md) | Offer editable budget proposals that reduce setup work while leaving allocation decisions with the user. |
| F-051 | [AI financial analysis and chart explanations](planning/f-051-ai-financial-analysis.md) | Provide derived explanations of a selected financial view without allowing generated text to change the ledger or perform financial actions. |
| F-052 | [Trips, travel budgets, and currency](planning/f-052-trip-budget-currency.md) | Plan and review a trip independently from routine spending while preserving each purchase's original currency and date. |
| F-053 | [Spending maps and merchant visits](planning/f-053-spending-maps-merchant-visits.md) | Add a location-based view of recorded spending that remains useful when location access is unavailable. |
| F-054 | [Jobs, shifts, and pay estimates](planning/f-054-jobs-shifts-pay.md) | Connect recorded work to estimated earnings without implying that a shift proves an actual income payment. |
| F-056 | [Grocery lists and running totals](planning/f-056-grocery-list-running-total.md) | Help the user manage a shopping list and estimate the basket cost before recording a confirmed purchase. |
| F-057 | [Split bills and settlement](planning/f-057-split-bills-settlement.md) | Allocate a shared bill and track repayments without confusing each person's share with cash paid by the recorder. |
| F-058 | [Habit savings and weekend plans](planning/f-058-habit-weekend-savings.md) | Help the user compare an intentional spending habit with recorded behavior while labeling avoided costs as estimates. |
| F-059 | [Wishlists and warranty records](planning/f-059-wishlists-warranties.md) | Keep intended purchases and product cover information separate from completed spending, with dates and costs the user can inspect. |

## Subscriptions and app experience

| ID | Feature | Outcome |
| --- | --- | --- |
| F-060 | [Subscription records](experience/f-060-subscription-records.md) | Track a service commitment without treating an expected charge as a confirmed payment. |
| F-061 | [Trials, prepaid plans, and fixed terms](experience/f-061-service-lifecycle.md) | Show when a service starts charging, renews, or stops providing access. |
| F-062 | [Service cancellation, archives, and price history](experience/f-062-service-history.md) | Keep the history of a service after its future tracking changes. |
| F-063 | [Service templates, logos, and payment methods](experience/f-063-service-templates.md) | Reduce setup work while keeping service identification clear and editable. |
| F-064 | [Subscription cost views and currencies](experience/f-064-service-cost-views.md) | Explain the difference between average service cost, scheduled charges, and recorded payments. |
| F-065 | [Upcoming events and calendar](experience/f-065-upcoming-events.md) | Help the user find the next required action and review a whole period. |
| F-066 | [Reminder schedules and delivery status](experience/f-066-reminder-controls.md) | Give the user timely notice of service events and optional daily logging tasks. |
| F-067 | [Onboarding, guest use, and account linking](experience/f-067-onboarding-guest.md) | Let the user reach a complete first flow before optional service setup. |
| F-068 | [Setup guides and troubleshooting](experience/f-068-setup-guides.md) | Make optional system integrations understandable and testable by the user. |
| F-069 | [Private spaces and book switching](experience/f-069-private-spaces.md) | Keep separate financial contexts understandable and private by default. |
| F-070 | [Shared books, invitations, and roles](experience/f-070-shared-books.md) | Let people collaborate on a selected financial context with explicit authority. |
| F-071 | [Shared quotas, owner expiry, and offline access](experience/f-071-shared-access-boundaries.md) | Make collaboration limits predictable without deleting local work. |
| F-072 | [Local storage and offline work](experience/f-072-local-record-storage.md) | Keep approved financial actions usable when a network service is unavailable. |
| F-073 | [Sync queues, status, and conflict recovery](experience/f-073-sync-status-recovery.md) | Keep synchronized copies consistent while exposing uncertainty and pending work. |
| F-074 | [Backups and scoped restore](experience/f-074-backup-restore.md) | Give the user a clear recovery path with known coverage and consequences. |
| F-075 | [Scoped data deletion](experience/f-075-scoped-data-deletion.md) | Make record and account deletion precise across local and shared storage. |
| F-076 | [AI consent, data flow, quotas, and failures](experience/f-076-ai-consent-usage.md) | Give the user control over optional AI processing before any financial content leaves the device. |
| F-077 | [Private display and app access](experience/f-077-private-display-lock.md) | Reduce casual exposure of financial information on the device and system surfaces. |
| F-078 | [Optional diagnostics and support evidence](experience/f-078-optional-diagnostics.md) | Help diagnose failures without collecting unnecessary financial or identity data. |
| F-079 | [Dashboard blocks and primary figures](experience/f-079-dashboard-blocks.md) | Give the user a clear daily question and control over supporting information. |
| F-080 | [Appearance and presentation options](experience/f-080-appearance-options.md) | Let the user adjust presentation without losing meaning or accessibility. |
| F-081 | [Navigation, gestures, and reusable actions](experience/f-081-navigation-quick-actions.md) | Reduce repeated navigation while retaining visible and recoverable actions. |
| F-082 | [Accessible and adaptive interfaces](experience/f-082-accessible-adaptive-ui.md) | Make the planned financial flows usable with assistive technology and different layouts. |
| F-083 | [Language, calendar, and currency settings](experience/f-083-locale-calendar-currency.md) | Keep dates and amounts unambiguous for the selected language and locale. |
| F-084 | [Home Screen and Lock Screen widgets](experience/f-084-home-lock-widgets.md) | Keep a selected financial question visible outside the main app. |
| F-085 | [System entry, queries, and search](experience/f-085-system-entry-search.md) | Expose small approved actions through native system surfaces. |
| F-086 | [Future Watch companion](experience/f-086-watch-companion.md) | Plan a small wrist-based financial task after the iOS data and interaction contracts are stable. |
| F-087 | [Native Mac ledger](experience/f-087-mac-companion.md) | Review, capture and edit records, plan payments, analyze the book and sync with iPhone. |
| F-088 | [Purchases, entitlements, and Family Sharing](experience/f-088-purchases-entitlements.md) | Make optional paid access understandable without mixing it with financial-data sharing. |
| F-089 | [Permissions and service status](experience/f-089-permissions-service-status.md) | Show what each optional service needs and let the user control its access. |

## Connected records and integration

| ID | Feature | Outcome |
| --- | --- | --- |
| F-090 | [Read-only account connections](connections/f-090-read-only-account-connections.md) | Bring balances and history into the ledger through a user-approved connection. State coverage before access is granted. |
| F-091 | [Connection lifecycle and history](connections/f-091-connection-lifecycle-and-history.md) | Keep history usable when access expires. Distinguish stopping updates from deleting ledger records. |
| F-092 | [Bank feed review and settlement](connections/f-092-bank-feed-review-and-settlement.md) | Explain authorization and settlement changes. Combine bank evidence and captured records without double counting. |
| F-093 | [Transaction category splits](connections/f-093-transaction-category-splits.md) | Assign payment parts to categories or tags. Preserve the source and its account effect while reports use the reviewed parts. |
| F-094 | [Personal data API and access tokens](connections/f-094-personal-data-api.md) | Read authorized financial data and submit records from personal tools. Make interface rights visible and revocable. |
| F-095 | [Spreadsheet export destinations](connections/f-095-spreadsheet-export-destinations.md) | Create a report in an authorized cloud spreadsheet. Inspect destination and fields before export. |

## Budget and projection additions

| ID | Feature | Outcome |
| --- | --- | --- |
| F-100 | [Cash-backed budget funding](planning-additions/f-100-cash-backed-funding.md) | Fund a spending plan with money already held in eligible accounts, while keeping expected income visible as a separate estimate. |
| F-101 | [Budget reallocation and overspending cover](planning-additions/f-101-budget-reallocation.md) | Change budget priorities with a visible source and destination, then cover overspending without changing the original expense. |
| F-102 | [Category funding targets and sinking funds](planning-additions/f-102-category-funding-targets.md) | Prepare for predictable irregular costs by assigning money over time, with clear rules for amounts left from an earlier period. |
| F-103 | [Cash retention age](planning-additions/f-103-cash-retention-age.md) | Show how long received cash remained in the plan before it was spent, using an explained historical measure. |
| F-104 | [Debt payoff scenarios](planning-additions/f-104-debt-payoff-scenarios.md) | Compare repayment schedules before the user changes a debt plan, with explicit interest and payment assumptions. |
| F-105 | [Credit card repayment reserves](planning-additions/f-105-credit-card-reserves.md) | Show cash set aside for card repayment separately from card debt, purchase expenses, and the card credit limit. |
| F-106 | [Capital growth scenarios](planning-additions/f-106-capital-growth-scenarios.md) | Compare possible future capital values from stated assumptions without changing recorded assets or implying a guaranteed return. |

## Discovery, services, and access

| ID | Feature | Outcome |
| --- | --- | --- |
| F-110 | [Subscription discovery from ledger feeds](experience-additions/f-110-ledger-subscription-discovery.md) | Find possible service commitments in received transactions and let the user decide which ones to track. |
| F-111 | [Recurring charge and price review](experience-additions/f-111-recurring-charge-review.md) | Help the user inspect unexpected service charges without treating a detection result as proof of an error or fraud. |
| F-112 | [External service cancellation assistance](experience-additions/f-112-external-cancellation-assistance.md) | Help the user request cancellation of an eligible external service and understand whether the request has completed. |
| F-113 | [Bill negotiation and savings verification](experience-additions/f-113-bill-negotiation-requests.md) | Plan an optional request to reduce a service bill while keeping proposed savings separate from confirmed financial results. |
| F-114 | [Optional credit monitoring](experience-additions/f-114-credit-monitoring.md) | Plan optional access to externally supplied credit information and changes over time, separate from manually tracked credit-card balances. |
| F-115 | [Encrypted file sync in user-owned storage](experience-additions/f-115-user-owned-encrypted-file-sync.md) | Offer an optional sync model in which the user controls the cloud location that stores the encrypted financial file. |
| F-116 | [External identity and account sessions](experience-additions/f-116-external-identity-and-sessions.md) | Plan identity and remote-account access controls for optional external services, separate from the device's application lock. |
| F-117 | [Future browser access](experience-additions/f-117-future-browser-access.md) | Describe future access from a desktop browser, distinct from the native Mac ledger. |
| F-118 | [Scheduled financial report delivery](experience-additions/f-118-scheduled-report-delivery.md) | Plan optional delivery of periodic financial reports, separate from an export that the user requests once. |
| F-119 | [Optional identity breach alerts](experience-additions/f-119-identity-breach-alerts.md) | Let the user check selected contact identifiers against externally reported breaches and understand available recovery steps. |

## Conditional provider actions

These are future provider-dependent paths. Inclusion does not select a provider,
issue a card, or authorize a financial action. Each needs separate execution
authority, confirmed results, and an implementation decision.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-130 | [Provider payment, transfer, and exchange handoff](provider-actions/f-130-provider-payment-handoff.md) | Plan a user-confirmed route to an eligible provider for an actual payment, transfer, or currency exchange. A ledger entry cannot move money. |
| F-131 | [Provider autopayment mandate lifecycle](provider-actions/f-131-provider-autopayment-mandates.md) | Plan control of an external instruction that can pay repeatedly. Keep this instruction separate from a reminder or a local recurrence rule. |
| F-132 | [Provider card and merchant payment controls](provider-actions/f-132-provider-card-merchant-controls.md) | Plan user-confirmed controls that restrict a provider card or merchant charge. Keep charge blocking separate from ending a service contract. |
| F-133 | [Payment dispute and refund handoff](provider-actions/f-133-provider-dispute-refund-handoff.md) | Plan an inspectable route from an unexpected charge to merchant contact or a provider dispute, without promising a refund. |

## Personal financial facts and open statistics

The [separate overview](../insights/README.md) gives examples, calculation
boundaries, and source requirements.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-140 | [Comparison profile and basis](insights/f-140-comparison-profile-and-basis.md) | Prepare a compatible value before comparison with a population distribution. Keep income, consumption, and net wealth as separate measures. |
| F-141 | [Income distribution position](insights/f-141-income-distribution-position.md) | Show how a compatible income value compares with a supported country or global income distribution. Explain the estimated position and the limits of its evidence. |
| F-142 | [Net wealth distribution position](insights/f-142-net-wealth-distribution-position.md) | Compare reviewed net wealth with a supported country or global wealth distribution. Keep this stock measure separate from income over a period. |
| F-143 | [Population reach and cohorts](insights/f-143-population-reach-and-cohorts.md) | Translate a supported distribution position into an estimated population range. Explain whose values are below or above the reviewed value. |
| F-144 | [Purchase and period-cost wage equivalents](insights/f-144-purchase-wage-equivalents.md) | Explain purchase or period cost as an earnings equivalent, named as life time that the person spent. No text says that a purchase shortens life. |
| F-145 | [Savings and disposable-income time equivalents](insights/f-145-savings-time-equivalents.md) | Explain how many stated saving periods a cost represents, separately from the work needed to earn its full price. |
| F-146 | [Cumulative costs and alternative-use scenarios](insights/f-146-cumulative-cost-scenarios.md) | Put repeated costs in context and compare future uses with explicit assumptions. |
| F-147 | [Published cost and purchasing-power context](insights/f-147-published-cost-context.md) | Explain a recorded amount with comparable published statistics and price indexes. |
| F-148 | [Personal financial fact feed](insights/f-148-personal-fact-feed.md) | Present interesting financial comparisons with an inspectable calculation and enough context to understand what each statement means. |
| F-149 | [Fact privacy and user controls](insights/f-149-fact-privacy-controls.md) | Let the user enjoy personal comparisons while controlling sensitive inputs, notifications, and disclosure. |
| F-150 | [Statistical source catalog and metric contracts](insights/f-150-statistical-source-contracts.md) | Define which public statistical series can support a financial fact and what each series actually measures. |
| F-151 | [Statistical retrieval, updates, and offline use](insights/f-151-statistical-data-retrieval.md) | Retrieve approved public statistics without replacing a valid result with incomplete, incompatible, or unauthorized data. |
| F-152 | [Statistical normalization and comparability](insights/f-152-statistical-comparability.md) | Align a user's selected financial basis with public statistics before calculating a comparison or time equivalent. |
| F-153 | [Statistical provenance, freshness, and uncertainty](insights/f-153-statistical-provenance-and-availability.md) | Make every statistical fact understandable through its evidence, age, uncertainty, and limits of availability. |
| F-270 | [Life-time estimate](insights/f-270-life-time-estimate.md) | Give an opt-in group estimate of remaining life time from a bundled life table, and show the work time of a cost as a share of it. The profile stays on the device. |

## AI analysis and provider connections

The [AI overview](../ai/README.md) connects analysis, provider conditions, and
selected defaults and future feasibility gates.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-160 | [AI provider selection and routing policy](ai/f-160-provider-selection.md) | Choose an eligible processing route for each financial task with visible identity, capability, recipients, and payment basis. |
| F-161 | [Whole-data analysis scope and coverage](ai/f-161-analysis-scope-coverage.md) | Analyze all authorized financial domains while keeping the scope, gaps, and access boundaries inspectable. |
| F-162 | [Cross-domain financial conversation](ai/f-162-financial-conversation.md) | Answer questions across the selected financial data with traceable evidence and read-only access. |
| F-163 | [Cross-domain insights and reviewed suggestions](ai/f-163-analysis-insights-suggestions.md) | Find useful patterns across financial domains and offer inspectable suggestions with clear limits. |
| F-164 | [Financial retrieval and context preparation](ai/f-164-retrieval-context.md) | Prepare a relevant, permission-checked context without silently losing important financial coverage. |
| F-165 | [Evidence-backed AI output and quality controls](ai/f-165-grounded-output-quality.md) | Keep generated explanations consistent with authoritative financial data and make unsupported claims visible. |
| F-166 | [AI run history, cancellation, and result control](ai/f-166-run-history-control.md) | Let users understand and control each analysis attempt and its retained results. |
| F-167 | [Optional periodic AI financial reviews](ai/f-167-periodic-reviews.md) | Offer recurring financial summaries under a bounded, revocable analysis policy. |
| F-180 | [Apple on-device model readiness](ai/f-180-apple-on-device-model-readiness.md) | Make local analysis available when device, operating system, model, and language support the task. |
| F-181 | [Apple local analysis sessions](ai/f-181-apple-local-analysis-sessions.md) | Explain selected financial evidence through bounded, read-only local sessions. |
| F-182 | [Apple guided output and read-only tools](ai/f-182-apple-guided-output-and-tools.md) | Use structured Apple responses with application checks for meaning, arithmetic, and access. |
| F-183 | [Apple local context and chunk budgets](ai/f-183-apple-local-context-and-chunk-budgets.md) | Fit authorized evidence into local context with visible coverage and unchanged calculations. |
| F-184 | [ChatGPT plan eligibility and connection](ai/f-184-chatgpt-plan-eligibility.md) | Let an eligible user connect a ChatGPT plan through an approved application route. |
| F-185 | [ChatGPT authorization and isolated sessions](ai/f-185-chatgpt-authorization-sessions.md) | Keep ChatGPT sessions verifiable and separate across accounts and workspaces. |
| F-186 | [ChatGPT plan inference and usage limits](ai/f-186-chatgpt-plan-inference-usage.md) | Run analysis with the selected ChatGPT plan and show its usage path. |
| F-187 | [ChatGPT unavailable states and manual alternatives](ai/f-187-chatgpt-unavailable-alternatives.md) | Keep financial work usable when direct ChatGPT plan integration is unavailable. |
| F-188 | [Conditional Apple Private Cloud Compute analysis](ai/f-188-conditional-apple-private-cloud-compute.md) | Plan optional Apple cloud analysis for eligible installations with explicit authorization. |
| F-190 | [Secure user-owned API profiles](ai/f-190-secure-byok-profiles.md) | Connect a personal API account with credentials separate from financial records, spaces, and purchases. |
| F-191 | [Direct OpenAI API analysis](ai/f-191-openai-direct-analysis.md) | Use the user's OpenAI API account with a visible recipient and billing identity. |
| F-192 | [Direct Anthropic API analysis](ai/f-192-anthropic-direct-analysis.md) | Use the user's Anthropic API account with explicit direct access and billing identity. |
| F-193 | [OpenRouter recipients and route policy](ai/f-193-openrouter-route-policy.md) | Use an OpenRouter key with controlled recipients, upstream endpoints, and billing sources. |
| F-194 | [Model discovery and capability contracts](ai/f-194-model-capability-contracts.md) | Offer models that satisfy the selected task and privacy policy with explicit capability evidence. |
| F-195 | [Provider usage, cost, and error recovery](ai/f-195-provider-usage-cost-recovery.md) | Explain estimates, app allowances, provider charges, and failures separately. |

## Planned purchases and expenses

The [planned spending overview](../planned-spending/README.md) defines a
dedicated screen, shared rules, and complete paths.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-200 | [Dedicated planned spending screen](planned-spending/f-200-plans-screen.md) | Keep intended purchases and future costs together in a dedicated screen with clear scope and next actions. |
| F-201 | [Planned purchase details](planned-spending/f-201-purchase-details.md) | Prepare a purchase intention with enough detail to estimate, fund, and later check the actual purchase. |
| F-202 | [Planned events and multi-stage expenses](planned-spending/f-202-event-expenses.md) | Prepare future costs such as relocation or travel with multiple amounts, dates, and payment stages. |
| F-203 | [Cost estimates and revisions](planned-spending/f-203-cost-estimates.md) | Explain the expected total and its uncertainty before a purchase or expense occurs. |
| F-204 | [Plan funding and shared reservations](planned-spending/f-204-plan-funding.md) | Show what money is assigned to a plan without creating another account balance or reserving the same cash twice. |
| F-205 | [Plan affordability and timing scenarios](planned-spending/f-205-plan-scenarios.md) | Compare plan timing against other obligations with visible cash-flow assumptions. |
| F-206 | [Plan lifecycle and milestone reminders](planned-spending/f-206-plan-lifecycle.md) | Keep intention, commitment, payment, and fulfillment understandable throughout a plan. |
| F-207 | [Plan payments, refunds, and reconciliation](planned-spending/f-207-plan-actuals.md) | Connect intended costs with actual records and inspect variance without counting a payment twice. |
| F-208 | [Plan option comparison and financial context](planned-spending/f-208-plan-comparison.md) | Compare ways to satisfy an intention with traceable costs and user-selected assumptions. |

## Shortcuts finance automation

The [automation overview](../automation/README.md) connects action contracts,
current platform evidence, privacy, and future validation.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-220 | [Typed finance action contracts](automation/f-220-action-contracts.md) | Make finance actions predictable building blocks in Shortcuts. |
| F-221 | [Scoped finance query actions](automation/f-221-query-actions.md) | Return exact, permission-checked finance results for composition and system use. |
| F-222 | [Finance entity identity and system context](automation/f-222-finance-entities.md) | Keep saved action references stable and authorized across system surfaces. |
| F-223 | [Composable results, batch actions, and replay control](automation/f-223-composition-replay.md) | Connect actions without losing provenance or recording the same event twice. |
| F-224 | [Automation profiles, setup, and health](automation/f-224-automation-profiles.md) | Set up bounded finance workflows with a visible source, destination, and recording policy. |
| F-225 | [Message and email finance capture](automation/f-225-message-email-capture.md) | Turn selected communications into traceable finance candidates through user-configured workflows. |
| F-226 | [Screenshot and selected-content finance capture](automation/f-226-visual-text-capture.md) | Start an inspectable draft from a selected image, text, or supported screen context. |
| F-227 | [Shortcuts storage and workflow checkpoints](automation/f-227-shortcut-storage.md) | Reuse minimal workflow state without turning system storage into the financial database. |
| F-228 | [Shared and synced automation rebinding](automation/f-228-automation-rebinding.md) | Keep shared or synced workflows from writing to the wrong book or duplicating capture. |
| F-229 | [User-selected shortcut widget launcher](automation/f-229-system-shortcut-widget.md) | Offer a conditional widget button for a shortcut chosen by the user. |
| F-230 | [Protected action execution and target policy](automation/f-230-protected-execution.md) | Keep finance actions inside approved device, authentication, and foreground boundaries. |
| F-231 | [Action cancellation, undo, and long-running work](automation/f-231-action-lifecycle.md) | Make interrupted or reversible action results understandable without pretending to reverse outside effects. |
| F-232 | [Action review and interactive results](automation/f-232-action-review.md) | Show enough information to approve a finance action without mutating data while rendering results. |
| F-233 | [Intelligent shortcut composition and model boundaries](automation/f-233-intelligent-shortcuts.md) | Use intelligent system actions with minimized finance context and reviewed generated results. |
| F-234 | [Scheduled and contextual finance recipes](automation/f-234-context-recipes.md) | Run bounded bookkeeping or review tasks from eligible time and context triggers. |
| F-235 | [Planning and obligation shortcut actions](automation/f-235-planning-actions.md) | Compose purchase, expense, goal, and obligation tasks through the same reviewed domain flows. |
| F-236 | [Report, fact, and export shortcut outputs](automation/f-236-report-export-actions.md) | Make scoped finance reports usable downstream with explicit data-disclosure boundaries. |
| F-237 | [User-initiated shortcut URL handoff](automation/f-237-shortcut-url-handoff.md) | Launch a user-selected workflow from the app with visible return and recovery states. |

## Financial connector plugins

The [connector plan](../connectors/README.md) defines bundled adapters, data rights,
shared ingestion, and the contributor path.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-240 | [Connector catalog and capability discovery](connectors/f-240-catalog-capabilities.md) | Find eligible bundled financial sources and understand their actual coverage. |
| F-241 | [Compiled connector contract and registry](connectors/f-241-contract-registry.md) | Add source-specific behavior through a reviewed repository adapter and a stable host contract. |
| F-242 | [Connector authorization and scoped credentials](connectors/f-242-authorization.md) | Connect through a supported authorization route with explicit rights and secret handling. |
| F-243 | [Connected account selection and binding](connectors/f-243-account-binding.md) | Map selected source accounts to the correct local accounts without importing unrelated data. |
| F-244 | [Normalized bank and payment-service evidence](connectors/f-244-bank-evidence.md) | Represent source money, balance basis, dates and status precisely before ledger review. |
| F-245 | [Exchange and investment connector datasets](connectors/f-245-exchange-datasets.md) | Import supported asset activity without confusing orders, trades, transfers, fees or valuation. |
| F-246 | [Resumable feed refresh and historical backfill](connectors/f-246-sync-backfill.md) | Refresh and recover source history with safe checkpoints and honest coverage. |
| F-247 | [Connector correction and overlap review](connectors/f-247-correction-review.md) | Reconcile imported source changes while keeping intended transactions and user corrections. |
| F-248 | [Connector health, refresh and recovery](connectors/f-248-health-recovery.md) | Show actual connection freshness, gaps and recoverable failures. |
| F-249 | [Connector pause, revocation and data retention](connectors/f-249-revocation-retention.md) | Stop financial access and explain what happens to credentials, drafts and accepted records. |
| F-250 | [Connector transport and privacy controls](connectors/f-250-transport-privacy.md) | Limit financial data and credentials to declared sources, destinations and retention. |
| F-251 | [Connector contributor kit and conformance tests](connectors/f-251-contributor-kit.md) | Let a contributor add a financial system through a documented, testable extension path. |
| F-252 | [Connector availability and controlled retirement](connectors/f-252-availability-retirement.md) | Offer only reviewed working source routes and stop broken ones while preserving financial history. |

## Purchase decisions

The [purchase decisions overview](../purchase-decisions/README.md) defines the
check, wait, decision, review, and commitment rules, and the screen that holds
them. No feature blocks a payment.

| ID | Feature | Outcome |
| --- | --- | --- |
| F-260 | [Purchase check](purchase-decisions/f-260-purchase-check.md) | Show what a possible purchase does to the user's budget, allowance, goals, and recent spending before payment. |
| F-261 | [Waiting period and reflection](purchase-decisions/f-261-waiting-period-reflection.md) | Put a possible purchase on a price-based wait, with reasons and a desire rating at start and at end. |
| F-262 | [Decision outcomes and not-spent amounts](purchase-decisions/f-262-decision-outcomes.md) | Record bought, skipped, or still waiting; link the actual; keep not-spent amounts as estimates. |
| F-263 | [Purchase review and return windows](purchase-decisions/f-263-purchase-review-return-windows.md) | Ask "Worth it?" after a purchase and remind the user before a return window closes. |
| F-264 | [Personal purchase patterns](purchase-decisions/f-264-purchase-patterns.md) | Show when and where purchases happen and which ones the user marked not worth it. |
| F-265 | [Spending commitments](purchase-decisions/f-265-spending-commitments.md) | Let the user set rules that become stricter at once and less strict only after a delay. |
| F-266 | [No-spend challenges](purchase-decisions/f-266-no-spend-challenges.md) | Track a no-spend or capped period from actuals, not from check-ins. |
| F-267 | [Purchase check from Shortcuts and Siri](purchase-decisions/f-267-purchase-check-shortcuts.md) | Run the purchase check as an App Intent and from an "App is opened" automation. |
| F-268 | [Payment tap feedback](purchase-decisions/f-268-payment-tap-feedback.md) | After a Wallet tap, show the draft's effect on the envelope and allowance, marked "Not confirmed". |
| F-269 | [Financing cost check](purchase-decisions/f-269-financing-cost-check.md) | Show the total paid, extra cost, and future payments of an installment or pay-later choice. |
