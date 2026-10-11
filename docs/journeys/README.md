# User journey registry

The [product decision baseline](../product-decisions.md) resolves the owner
interview and delegated defaults. The first local stage includes accounts,
opening balances, operations, correction/relaunch, transfers, categories,
multiple fiat currencies, attachments and file import. Later sync/shared work
requires E2EE. All external routes remain conditional on a supported backend-free
mechanism. These planned paths are acceptance inputs, not execution evidence.

Veyrandi planned user journeys: 150 paths. Updated 2026-10-11.

All entries have status **Planned**. These paths join the scope in the
[feature registry](../features/README.md); they do not describe implemented app
behavior or select a release. Each path states the starting conditions, user
steps, observable result, recovery, selected defaults and activation gates.

Use [functional coverage](../features/coverage.md) to find the owning features
and [gap review](../features/gap-review.md) to inspect the catalog additions.
Synthetic amounts illustrate acceptance checks, not a production calculation.
Feature descriptions own shared rules; a journey does not override them.

## Use in a feature change

Select one bounded journey using the approved product/domain defaults. Turn the path
and its failure alternatives into OpenSpec WHEN/THEN scenarios and public test
boundaries. Implement one vertical slice using the
[development workflow](../development-workflow.md). Verify actual behavior
before changing a feature's status. Future companions and provider routes need
separate scope and authority decisions.

## Connected records and integration

| ID | Journey | Outcome |
| --- | --- | --- |
| J-001 | [First local expense](records/j-001-first-local-expense.md) | Record a first expense and verify the local account balance. |
| J-002 | [Correct and duplicate a record](records/j-002-correct-and-duplicate-record.md) | Find a payment, correct its amount, and reuse its details for a separate purchase. |
| J-003 | [Foreign currency transfer with a fee](records/j-003-foreign-currency-transfer-fee.md) | Move money between two accounts and keep the fee separate from the transferred principal. |
| J-004 | [Classification and template entry](records/j-004-classification-and-template-entry.md) | Reuse a merchant rule and a template while keeping account and label choices visible. |
| J-005 | [Multi-item voice drafts](records/j-005-multi-item-voice-drafts.md) | Turn spoken input into separately reviewable one-time and recurring records. |
| J-006 | [Shared receipt to expense](records/j-006-shared-receipt-to-expense.md) | Create a checked expense from an image shared by another application. |
| J-007 | [Invoice to recorded payment](records/j-007-invoice-to-recorded-payment.md) | Keep an unpaid invoice separate from an actual payment and link evidence when payment arrives. |
| J-008 | [Wallet capture setup and recovery](records/j-008-wallet-capture-setup-and-recovery.md) | Configure an eligible payment capture action and recover from a missed trigger. |
| J-009 | [Overlapping notification review](records/j-009-overlapping-notification-review.md) | Distinguish duplicate messages from two separate purchases and from a planned bill. |
| J-010 | [Partial file import](records/j-010-partial-file-import.md) | Import a valid subset while preserving failed and duplicate rows for review. |
| J-011 | [Trace a total and export evidence](records/j-011-trace-total-and-export.md) | Explain a report total through its source records and create a matching portable document. |
| J-012 | [Offline save and sync conflict](records/j-012-offline-save-and-sync-conflict.md) | Keep a local record usable and resolve competing edits when optional synchronization resumes. |
| J-013 | [Connect a read-only account](records/j-013-connect-read-only-account.md) | Add selected institution history without overlapping existing manual records. |
| J-014 | [Reconnect and retain history](records/j-014-reconnect-and-retain-history.md) | Restore expired access, review history continuity, and later revoke the connection without losing accepted records. |
| J-015 | [Pending payment to settlement](records/j-015-pending-payment-to-settlement.md) | Reconcile a manual capture with changing bank evidence and preserve user corrections. |
| J-016 | [Split a purchase and cash transfer](records/j-016-split-purchase-and-cash-transfer.md) | Allocate one mixed purchase across categories and distinguish cash received from spending. |
| J-017 | [Personal API access and revocation](records/j-017-personal-api-access-and-revocation.md) | Use a scoped personal integration without granting broader space or bank authority. |
| J-018 | [Export a cloud spreadsheet](records/j-018-export-cloud-spreadsheet.md) | Create an external report copy with a visible destination and unchanged ledger data. |

## Budget and projection additions

| ID | Journey | Outcome |
| --- | --- | --- |
| J-020 | [Complete a budget cycle](planning/j-020-budget-cycle.md) | Create a period plan, record spending, and review its carry-forward effects. |
| J-021 | [Reconcile a split paycheck](planning/j-021-split-paycheck.md) | Compare expected income with partial actual receipts and their destination accounts. |
| J-022 | [Confirm a recurring bill once](planning/j-022-recurring-bill.md) | Process a due obligation and link its actual payment without duplicate spending. |
| J-023 | [Track card installments and repayment](planning/j-023-card-installments.md) | Follow a purchase, its installment obligations, and repayments without counting the purchase twice. |
| J-024 | [Contribute to and withdraw from a goal](planning/j-024-goal-contribution.md) | Move money for a savings goal and keep goal progress, cash, and net worth consistent. |
| J-025 | [Record and value an investment](planning/j-025-investment-value.md) | Record an asset trade, then compare its current value and allocation with the original cash movement. |
| J-026 | [Estimate and record deposit interest](planning/j-026-deposit-interest.md) | Review an interest estimate and later record the actual receipt as a separate event. |
| J-027 | [Split and settle a shared bill](planning/j-027-split-settlement.md) | Allocate a paid bill among participants and track partial settlement independently from purchase spending. |
| J-028 | [Explain and correct a reported amount](planning/j-028-report-explanation.md) | Follow a report total to its source records, optionally explain it, and correct a mistaken record. |
| J-029 | [Plan and close a trip](planning/j-029-trip-completion.md) | Track trip spending in its chosen currency and review the completed trip. |
| J-030 | [Relate work to a purchase and warranty](planning/j-030-work-purchase.md) | Compare work earnings with an intended purchase, then preserve its actual price and warranty information. |
| J-031 | [Review a business period](planning/j-031-business-period.md) | Inspect client-related income and costs in a separate context, then produce a user-entered summary. |
| J-032 | [Finish shopping and confirm checkout](planning/j-032-grocery-checkout.md) | Use a shopping estimate during the trip, then record the real checkout amount once. |
| J-033 | [Review habit savings and a weekend plan](planning/j-033-habit-weekend.md) | Compare a habit baseline with recorded behavior, then distinguish avoided-cost estimates from actual saved cash. |
| J-034 | [Fund actual cash and cover overspending](planning/j-034-cash-funding-cover.md) | Assign received cash, then move a category reserve to cover a real expense shortage. |
| J-035 | [Prepare for an irregular bill](planning/j-035-irregular-bill-funding.md) | Accumulate a category reserve and distinguish a repeat contribution from a refill target. |
| J-036 | [Reserve future cash and inspect retention](planning/j-036-future-cash-retention.md) | Fund a future period with actual money and inspect a separate historical cash retention measure. |
| J-037 | [Compare and track debt payoff plans](planning/j-037-debt-payoff-comparison.md) | Compare repayment strategies and extra payments, then link a real repayment to the selected plan. |
| J-038 | [Fund and repay a credit card purchase](planning/j-038-funded-card-purchase.md) | Reserve actual cash for a card purchase, then record repayment without duplicating spending. |
| J-039 | [Compare capital growth assumptions](planning/j-039-capital-growth-comparison.md) | Compare possible future capital values and preserve the distinction between contributions and valuation gains. |

## Discovery, services, and access

| ID | Journey | Outcome |
| --- | --- | --- |
| J-040 | [Service setup through payment and cancellation](experience/j-040-service-lifecycle-to-history.md) | Keep one service understandable from its initial trial through observed payment and later cancellation. |
| J-041 | [Guest records through account linking](experience/j-041-guest-to-account-link.md) | Keep guest records intact while the user chooses whether to connect an application account. |
| J-042 | [Invitation through collaboration and leaving](experience/j-042-shared-book-to-leave.md) | Let two people collaborate in one book while preserving their private data and clear ownership. |
| J-043 | [Backup restore through derived-view reconciliation](experience/j-043-backup-restore-reconciliation.md) | Restore a selected snapshot with a clear effect on records, pending changes, and derived views. |
| J-044 | [AI permission through consent and cancellation](experience/j-044-ai-permission-consent-and-cancellation.md) | Make optional AI processing controllable while preserving the manual path and unchanged ledger. |
| J-045 | [Paid access through shared expiry and restore](experience/j-045-shared-entitlement-expiry-and-restore.md) | Explain paid access changes across an owner and an offline member without loss of financial records. |
| J-046 | [Display privacy across application and system surfaces](experience/j-046-privacy-across-system-surfaces.md) | Keep a user's financial display choice consistent when the application moves between foreground and system surfaces. |
| J-047 | [Locale and accessibility through entry and reminders](experience/j-047-locale-accessibility-and-events.md) | Keep one event's financial meaning clear after presentation, calendar, and accessibility changes. |
| J-048 | [Received ledger history through subscription discovery](experience/j-048-feed-to-subscription-discovery.md) | Turn evidence from an authorized transaction feed into a reviewed tracking record without duplicate payments. |
| J-049 | [Unexpected charge through evidence review](experience/j-049-unexpected-charge-review.md) | Help the user decide what an unexpected service charge means before taking an external action. |
| J-050 | [Cancellation request through confirmation and follow-up](experience/j-050-cancellation-request-to-follow-up.md) | Follow an external cancellation request to a supported result without confusing it with a local tracking edit. |
| J-051 | [Bill negotiation through verified savings](experience/j-051-bill-negotiation-to-verified-savings.md) | Assess a proposed reduction against later bills and the agreed fees, rather than treating an offer as earned savings. |
| J-052 | [Credit enrollment through a source change alert](experience/j-052-credit-enrollment-to-change-alert.md) | Give a user an understandable externally supplied credit history and alert without promising a lending outcome. |
| J-053 | [User-owned file sync through access loss and recovery](experience/j-053-encrypted-file-sync-and-recovery.md) | Keep local records recoverable while an optional encrypted file synchronizes between authorized devices. |
| J-054 | [External identity through session revocation](experience/j-054-identity-and-session-revocation.md) | Protect remote service access while preserving local-only financial tracking and separate permissions. |
| J-055 | [Scheduled report through delivery failure and recovery](experience/j-055-scheduled-report-to-delivery-recovery.md) | Send only an approved periodic report and make generation and delivery failures understandable. |
| J-056 | [Future browser review through session expiry and sign-out](experience/j-056-future-browser-session-to-sign-out.md) | Plan a larger-screen review path that respects the same data scope and remote access controls as mobile. |
| J-057 | [Dashboard personalization through accessible navigation](experience/j-057-personalization-and-navigation.md) | Keep financial meaning and navigation clear while the user changes the dashboard. |
| J-058 | [Identity breach check through account recovery guidance](experience/j-058-breach-check-to-recovery.md) | Review a source-supported contact-identifier breach result without confusing it with financial fraud. |

## Conditional provider actions

| ID | Journey | Outcome |
| --- | --- | --- |
| J-060 | [Confirm a provider transfer and reconcile it](provider-actions/j-060-confirm-provider-transfer.md) | Complete one eligible transfer or exchange and show one actual movement. |
| J-061 | [Pause an autopayment and recover a failed execution](provider-actions/j-061-manage-provider-autopayment.md) | Control an external mandate and reconcile each execution. |
| J-062 | [Block a recurring charge and separately cancel a service](provider-actions/j-062-block-charge-cancel-service.md) | Stop an eligible provider charge route and track service cancellation independently. |
| J-063 | [Use a virtual card and track a later refund or dispute](provider-actions/j-063-virtual-card-refund-dispute.md) | Choose an eligible card route and follow an actual charge through refund or dispute. |

## Cross-feature paths and future companions

| ID | Journey | Outcome |
| --- | --- | --- |
| J-064 | [Review an AI budget allocation](continuity/j-064-review-ai-budget-allocation.md) | Review, edit, and explicitly accept valid AI allocation suggestions. |
| J-065 | [Future Apple companion entry and review](continuity/j-065-future-apple-companion-continuity.md) | Continue a selected task on a future approved watch or Mac companion. |

## Personal financial facts and open statistics

| ID | Journey | Outcome |
| --- | --- | --- |
| J-070 | [Prepare a comparison profile](insights/j-070-prepare-comparison-profile.md) | Prepare a personal value with a clear statistical basis before requesting a rank. |
| J-071 | [View an income position](insights/j-071-view-income-position.md) | Read a supported income band and understand why a second comparison may be unavailable. |
| J-072 | [Compare negative net wealth](insights/j-072-compare-negative-net-wealth.md) | Include liabilities and incomplete assets before comparing net wealth. |
| J-073 | [Read population reach](insights/j-073-read-population-reach.md) | Read an estimated lower-value population range and inspect cohort eligibility. |
| J-074 | [Explain an actual purchase in work equivalents](insights/j-074-purchase-work-equivalent.md) | Inspect the earnings equivalent of a confirmed purchase and its corrected net cost. |
| J-075 | [Compare work time with saving time](insights/j-075-work-versus-saving-time.md) | Compare a remaining purchase goal with an observed saving pace while keeping earnings equivalents separate. |
| J-076 | [Compare recurring cost alternatives](insights/j-076-recurring-cost-alternatives.md) | Inspect cumulative actual charges and compare future uses of a recurring amount. |
| J-077 | [Inspect a published purchasing-power comparison](insights/j-077-purchasing-power-context.md) | Explain a price-index comparison from compatible published inputs and inspect its statistical meaning. |
| J-078 | [Inspect, save, and revisit a financial fact](insights/j-078-inspect-save-fact.md) | Understand a fact before keeping or sharing it. |
| J-079 | [Control financial fact privacy and delivery](insights/j-079-control-fact-privacy.md) | Configure discovery and optional sharing without exposing financial details by default. |
| J-080 | [Source contract through fact eligibility](insights/j-080-source-contract-to-eligible-fact.md) | Admit only a defined and permitted statistical basis into a personal fact. |
| J-081 | [Statistical update through offline recovery](insights/j-081-update-validation-to-offline-result.md) | Update a permitted statistical snapshot without exposing partial revisions as valid facts. |
| J-082 | [Basis alignment through a reproducible comparison](insights/j-082-basis-alignment-to-comparison.md) | Produce a comparison only after its user and statistical bases agree. |
| J-083 | [Fact evidence through a revised saved result](insights/j-083-evidence-to-revised-saved-fact.md) | Keep a saved statistical fact explainable when its source becomes stale or is revised. |

## AI analysis and provider connections

The [AI overview](../ai/README.md) connects analysis, provider conditions, and
selected defaults and future feasibility gates. All entries remain Planned.

| ID | Journey | Outcome |
| --- | --- | --- |
| J-090 | [Check Apple local analysis readiness](ai/j-090-check-apple-local-analysis-readiness.md) | Start a local explanation only when Apple on-device generation is ready. Use F-180, F-160, F-076, F-083, and F-051. |
| J-091 | [Ask follow-up questions in a local session](ai/j-091-ask-follow-up-questions-in-a-local-session.md) | Understand a selected financial report through local follow-up questions. Use F-181, F-161, F-162, F-165, F-166, and F-051. |
| J-092 | [Validate a local explanation with exact tools](ai/j-092-validate-a-local-explanation-with-exact-tools.md) | Get a structured explanation whose amounts come from deterministic financial services. Use F-182, F-162, F-165, and the relevant report features. |
| J-093 | [Explain a large selection within local capacity](ai/j-093-explain-a-large-selection-within-local-capacity.md) | Explain a large financial selection without claiming that omitted records were analyzed. Use F-183, F-164, F-165, and F-166. |
| J-094 | [Connect an eligible ChatGPT plan](ai/j-094-connect-chatgpt-plan.md) | Connect an eligible plan through an approved route and distinguish identity from inference permission. |
| J-095 | [Switch and disconnect ChatGPT sessions](ai/j-095-switch-disconnect-chatgpt.md) | Switch accounts without mixing credentials, then end local and provider access visibly. |
| J-096 | [Analyze with a ChatGPT plan and recover from limits](ai/j-096-analyze-with-chatgpt-plan.md) | Complete a permitted analysis and recover without changing its billing path silently. |
| J-097 | [Continue when direct ChatGPT access is unavailable](ai/j-097-chatgpt-manual-alternative.md) | Continue financial work with a deliberate manual handoff or another approved provider path. |
| J-098 | [Choose Apple Private Cloud Compute explicitly](ai/j-098-choose-apple-private-cloud-compute-explicitly.md) | Use the optional Apple cloud path with an explicit recipient and bounded financial context. Use F-188, F-160, F-161, F-076, F-165, and F-166. |
| J-100 | [User-owned key setup and rotation](ai/j-100-byok-setup-and-rotation.md) | Connect a personal API account and later replace its key without exposing secrets or changing financial data. |
| J-101 | [Direct OpenAI request to grounded answer](ai/j-101-openai-direct-grounded-answer.md) | Obtain a direct API answer from the user's selected OpenAI account with visible evidence and storage controls. |
| J-102 | [Anthropic workspace and retention eligibility](ai/j-102-anthropic-workspace-and-retention.md) | Use the intended Anthropic API workspace only when the selected model meets the user's privacy requirements. |
| J-103 | [OpenRouter setup to constrained route](ai/j-103-openrouter-constrained-route.md) | Use a personal OpenRouter API key without sending financial context to an unapproved endpoint or changing the billing source. |
| J-104 | [Model refresh to task eligibility](ai/j-104-model-refresh-to-task-eligibility.md) | Choose a model that can satisfy the task's output and privacy contract, during catalog changes or offline use. |
| J-105 | [Provider error to cost reconciliation](ai/j-105-provider-error-to-cost-reconciliation.md) | Recover from an API failure while preserving scope, recipient authorization, and an honest account of possible charges. |
| J-110 | [Choose an AI route without silent fallback](ai/j-110-choose-ai-route.md) | The run retains the chosen recipient and funding basis. An unavailable local or plan route cannot create a paid request. |
| J-111 | [Review a whole-data analysis scope](ai/j-111-review-whole-data-scope.md) | The analysis can describe its actual coverage. All-data selection does not claim every record was placed in the model context. |
| J-112 | [Ask across expenses, debts, and goals](ai/j-112-ask-cross-domain-question.md) | The conversation explains existing evidence and a labeled scenario without changing payments, debt, or allocations. |
| J-113 | [Review an AI finding and accept a separate proposal](ai/j-113-review-ai-finding.md) | Findings remain candidates. Only the separate user-confirmed flow applies a valid local plan change. |
| J-114 | [Analyze a long history with visible coverage](ai/j-114-analyze-long-history.md) | The result explains what was analyzed and what remains unavailable. Summary-derived evidence can be traced to original versions. |
| J-115 | [Reject a fabricated total or statistical claim](ai/j-115-validate-ai-claim.md) | A schema-valid answer is not enough. The final explanation retains authoritative values and rejects unsupported ranks. |
| J-116 | [Cancel, revisit, and delete an AI run](ai/j-116-control-ai-run.md) | Cancelled, failed, partial, and complete attempts remain distinguishable. Local deletion does not promise deletion from an external provider. |
| J-117 | [Enable and pause a periodic AI review](ai/j-117-manage-periodic-review.md) | The app distinguishes scheduled, generated, and notified reviews. A blocked run cannot silently select another route. |

## Planned purchases and expenses

The [planned spending overview](../planned-spending/README.md) defines a
dedicated screen, shared rules, and complete paths. All entries remain Planned.

| ID | Journey | Outcome |
| --- | --- | --- |
| J-120 | [Open the dedicated plans screen](planned-spending/j-120-plans-screen.md) | The screen offers a separate planning entry point while confirmed account balances remain unchanged. |
| J-121 | [Plan a device or household purchase](planned-spending/j-121-purchase-intention.md) | A distinct purchase plan retains its estimate, source date, funding, and unresolved fields. It adds no ledger expense. |
| J-122 | [Plan a relocation with a refundable deposit](planned-spending/j-122-relocation-plan.md) | The plan prepares cash for the full event without describing a recoverable deposit as ordinary consumption. |
| J-123 | [Plan vacation tickets with staged payments](planned-spending/j-123-travel-payment-stages.md) | Booking, paid amount, and travel fulfillment remain distinct. The trip and ledger refer to the same underlying payments. |
| J-124 | [Revise an estimate and compare variants](planned-spending/j-124-estimate-revision.md) | A reviewed revision updates the plan and derived needs without altering confirmed spending or placing an order. |
| J-125 | [Fund competing plans without assigning cash twice](planned-spending/j-125-competing-plan-funding.md) | Assignments remain bounded by actual available funding. Priorities are visible, and no money is transferred or spent. |
| J-126 | [Move a plan after reviewing budget impact](planned-spending/j-126-plan-timing-scenario.md) | The accepted plan changes timing or cost explicitly. The forecast remains an estimate and creates no transaction. |
| J-127 | [Pause or cancel a plan with outstanding charges](planned-spending/j-127-plan-cancellation.md) | Cancellation changes intention and pending controls, while paid records and external obligations remain inspectable. |
| J-128 | [Reconcile a purchase and a later refund](planned-spending/j-128-plan-payment-refund.md) | The plan compares estimate and actuals without duplication. Refunds update cash and net spending through their owning records. |

## Shortcuts finance automation

The [automation overview](../automation/README.md) connects action contracts,
current platform evidence, privacy, and future validation. All entries remain Planned.

| ID | Journey | Outcome |
| --- | --- | --- |
| J-130 | [Build and test a typed expense action](automation/j-130-typed-expense.md) | The action validates the same input as manual entry and creates one intended result. |
| J-131 | [Query an exact scoped finance summary](automation/j-131-finance-query.md) | A scoped result remains distinct from an account balance, forecast, or unlabeled number. |
| J-132 | [Resolve a stored finance entity safely](automation/j-132-entity-resolution.md) | Stable identity prevents wrong-account substitution without creating cloud sync or another platform target. |
| J-133 | [Compose a batch with visible partial outcomes](automation/j-133-batch-composition.md) | Partial outcomes do not become a false all-saved response or repeated spending. |
| J-134 | [Forward an iOS27 bank notification into review](automation/j-134-notification-capture.md) | Only forwarded events become traceable candidates; no full notification inbox, history, or verified settlement is implied. |
| J-135 | [Capture a selected message or invoice email](automation/j-135-communication-capture.md) | Source text remains evidence for a candidate, not an automatic statement import or payment proof. |
| J-136 | [Capture a screenshot or selected table](automation/j-136-screenshot-capture.md) | Only selected or forwarded evidence creates a traceable draft; a screenshot is not a transaction by itself. |
| J-137 | [Resume a workflow from minimal stored state](automation/j-137-stored-checkpoint.md) | Persistent defaults help composition without becoming a second ledger or storing secrets. |
| J-138 | [Rebind a shared or synchronized automation](automation/j-138-shared-rebinding.md) | An imported workflow becomes usable through deliberate setup rather than guessed account mapping. |
| J-139 | [Configure a user-selected shortcut widget button](automation/j-139-shortcut-widget.md) | The widget launches the selected system workflow without promising arbitrary in-app invocation or finance success. |
| J-140 | [Handle locked or unsupported action execution](automation/j-140-execution-lock.md) | System locked-running settings never bypass app data protection or prove a saved record. |
| J-141 | [Cancel or undo a bounded finance action](automation/j-141-action-cancel-undo.md) | Interruption and undo have explicit outcomes; neither duplicates a write nor pretends to reverse a payment. |
| J-142 | [Review an action without side effects from rendering](automation/j-142-snippet-review.md) | Rendering or refresh creates no record. Only the explicit authorized write can commit the selected draft. |
| J-143 | [Inspect an intelligently generated finance shortcut](automation/j-143-intelligent-workflow.md) | Intelligent composition assists setup without granting generated text ledger authority or universal local privacy. |
| J-144 | [Run a scheduled or contextual finance review](automation/j-144-context-review.md) | Context starts a review or prompt, not proof of spending, delivery, or income. |
| J-145 | [Create a purchase plan through a shortcut](automation/j-145-shortcut-plan.md) | One intention is created without an order, payment, or account-balance change. |
| J-146 | [Inspect or fund a goal and match an obligation](automation/j-146-shortcut-funding.md) | Funding, transfer, contribution, and payment matching remain distinct reviewed operations. |
| J-147 | [Export a scoped report or validated fact](automation/j-147-shortcut-report.md) | The exported content retains its scope and provenance without exposing another book or secret. |
| J-148 | [Reconcile overlapping Wallet and notification captures](automation/j-148-overlapping-capture.md) | Reconciliation preserves one intended record without assuming identical amount means identical purchase. |
| J-149 | [Launch and return from a reviewed shortcut](automation/j-149-shortcut-url-handoff.md) | Launch a selected workflow and recover without turning a callback into write authority. |

## Financial connector plugins

The [connector plan](../connectors/README.md) defines bundled adapters, data rights,
shared ingestion, and the contributor path. All entries remain Planned.

| ID | Journey | Outcome |
| --- | --- | --- |
| J-150 | [Discover an eligible financial source](connectors/j-150-discover-source.md) | Only a declared eligible source can proceed to authorization. |
| J-151 | [Authorize a source through a browser flow](connectors/j-151-oauth-connection.md) | Approved read access is separate from account selection and import. |
| J-152 | [Connect with a restricted personal API key](connectors/j-152-api-key-connection.md) | The app has only its declared read operations, with key permission verification status visible. |
| J-153 | [Bind selected source accounts to a book](connectors/j-153-bind-accounts.md) | Imported evidence cannot choose an unselected destination. |
| J-154 | [Import and resume a bank history range](connectors/j-154-bank-backfill.md) | Progress, accepted records and unavailable history are distinct visible states. |
| J-155 | [Import exchange trades and transfer evidence](connectors/j-155-exchange-import.md) | Supported financial effects are counted once with source provenance. |
| J-156 | [Review a source correction and duplicate candidate](connectors/j-156-source-correction.md) | Source correction changes no unrelated record or user edit without review. |
| J-157 | [Recover an expired or interrupted connection](connectors/j-157-refresh-recovery.md) | Freshness reports actual persisted progress while previous history stays available. |
| J-158 | [Pause and disconnect without losing accepted history](connectors/j-158-disconnect-source.md) | Access stops locally and remote revocation status remains truthful. |
| J-159 | [Add a new connector in the repository](connectors/j-159-contribute-adapter.md) | A second independent financial source uses the same host without changing core ledger rules. |
| J-160 | [Handle a disabled or changed source adapter](connectors/j-160-adapter-retirement.md) | A broken source stops without deleting accepted finance records or hiding the gap. |
| J-161 | [Inspect connector data rights and privacy](connectors/j-161-connector-privacy.md) | Finance access has explicit bounded recipients and controls. |

## Purchase decisions

The [purchase decisions overview](../purchase-decisions/README.md) defines the
check, wait, decision, review, and commitment rules. All entries remain Planned.

| ID | Journey | Outcome |
| --- | --- | --- |
| J-170 | [Share a product link, run the check, and start a 7-day wait](purchase-decisions/j-170-check-and-wait.md) | The check shows facts with their basis; the wait starts only after the user confirms and moves no money. |
| J-171 | [Finish a wait, rate desire again, skip, and move the amount to a goal](purchase-decisions/j-171-skip-and-move-to-goal.md) | A skip shows a not-spent estimate; only a confirmed transfer or funding changes goal progress. |
| J-172 | [Finish a wait, buy, and confirm the matched actual with variance](purchase-decisions/j-172-buy-and-match.md) | A match candidate is not proof; the user confirms the actual and the variance to the last price. |
| J-173 | [Answer a purchase review and record a refund inside the return window](purchase-decisions/j-173-review-and-refund.md) | The review answer survives a refund, and the return reminder arrives before the window closes. |
| J-174 | [Inspect purchase patterns and add a commitment; cancel a pending loosening](purchase-decisions/j-174-patterns-and-commitment.md) | Patterns need enough answers, and a less strict commitment change waits for its delay and can be cancelled. |
| J-175 | [Run a no-spend month; a correction changes the status](purchase-decisions/j-175-no-spend-month.md) | Challenge status comes from actuals and shows Unknown while a draft is in scope. |
| J-176 | [Check a purchase from an "App is opened" automation](purchase-decisions/j-176-check-from-automation.md) | The automation starts a read-only check, not proof of a purchase or a block. |
| J-177 | [Get tap feedback for a payment that is later declined](purchase-decisions/j-177-declined-tap-feedback.md) | Feedback says "Not confirmed" and a declined payment leaves no effect on totals. |
| J-178 | [Compare paying now with four installments](purchase-decisions/j-178-pay-now-or-installments.md) | Total paid, extra cost, and future payments use user inputs and count the purchase cost once. |
