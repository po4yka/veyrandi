# Business model implementation

Status: implemented Core values, records and calculation foundation, 2026-10-04. This inventory maps the
accepted [logical model](data-model.md) and [business rules](domain-model.md) to
public Swift types. All types use the existing `VeyrandiCore` package target.
The product feature and journey registries remain Planned.

## Public boundary

Records are immutable `struct` values; policies and outcomes are typed `enum`
values. These types are `Sendable`. Stable `EntityID<Entity>` identities and
`ScopedReference<Entity>` relations bind each target type. `RecordMetadata` carries
space, revision, creation/update instants and lifecycle. `EntityPointer` accepts
only a typed reference to a `DomainEntity` and retains its target type in memory.
It is not a persistent type discriminator or a transport format.

Throwing constructors reject invalid intrinsic values. Aggregate validators take
explicit records to check totals, same-space relations, identity and cycles.
A scoped reference alone does not establish that its record exists. Storage and
application commands must supply and validate all referenced records, current
revisions and access state before an accepted write.

`ExactDecimal` uses strict plain base-ten input, exact parse round trips and
exact integer arithmetic. A result with more than 38 significant digits fails
with `precisionLoss`; an exponent outside -128 through 127 fails with
`outOfRange`. Repeating exact division fails with `precisionLoss`, and division
by zero fails as `invalidValue("division by zero")`. Half-even rounding is
explicit. `MoneyAllocator` uses exact integer arithmetic and the largest
remainder method, with ties resolved by ascending recipient-ID bytes, to preserve
minor units; the weight digits do not limit it. There is no product amount
ceiling; finite representation limits fail explicitly. Currency
codes come from a fiat catalog pinned in the product (`CurrencyCatalog`), so
acceptance does not depend on the operating system release. Metal, fund, unit of
account, composite and test codes are excluded, including XFO, XFU, XRE and XEU.
Historical fiat codes remain valid for dated records. `Currency(code:)` derives the
minor units from the catalog, and `Currency(code:minorUnits:)` fails with
`invalidValue("currency precision")` when the pair differs from it, so a code
cannot carry two precisions.

The [numerical contract](numerical-contracts.md) adds exact rational arithmetic,
explicit decimal quantization, units and outward intervals. Intermediate money
quotients and conversions retain exact fractions until a caller selects rounding.
The rational representation has a checked computational resource bound, separate
from product amount rules. [Numerical analytics](numerical-analytics.md) uses finite
floating-point estimates with explicit error bounds; it does not produce exact money.

The [calculation foundation](calculation-foundation.md) resolves a common read basis,
executes a typed arithmetic program and records its input and step trace. A snapshot
can be created only from this execution. Store and access generation checks detect
stale reads, including changed query membership. A trusted adapter supplies the read
basis and disclosure assertions; these values do not prove storage isolation or
remote authorization. The [financial engines](financial-engines.md) add accounting activity, obligation
calendars, forecasts and funding over explicit immutable reads. Durable commands
and financial screens remain separate work.

`FinancialDate` is a proleptic Gregorian date from year 1 through 9999. Day
arithmetic does not use a device time zone. `DateRoles` keeps the financial day,
captured local event with fractional seconds/zone/optional instant, bank booking
and value days, and recorded instant separate. Captured zones default to the
device zone and remain in the record. Future financial dates remain valid.

Archive retains financial effects. Trash excludes them. A balance before its
opening is unknown, and a trashed opening is unavailable. Negative balances are
valid; `FundingAvailability` separates available funding from deficit. The
`TrashGroup` recovery window is exactly 30 UTC days, from
`LifecycleState.recoveryWindow`. A `Space` name is trimmed, has
1 through 100 characters, and holds no control or format characters. Detailed revision payloads
are optional; command identity, expected revisions and replay outcome remain
explicit. Pure replay checks do not establish a durable transaction.

Security and service records contain public IDs, opaque credential handles,
wrapped material, consent scopes and outcomes. They contain no credential or
plain secret-key fields. Product access validation needs explicit current member,
device and access revision data. AI context validation resolves snapshot IDs,
revisions and periods, and checks a trusted caller's field disclosure scope.
The caller must classify all disclosed fields; arbitrary text is not classified
by inspecting its content. It does not establish remote enforcement or
E2EE. Restore selections map source spaces to explicitly reviewed destinations and
reject records outside archive coverage or explicitly excluded from the archive.

`DashboardBlockKind` follows the DESIGN.md dashboard block table: `cashFlow`, `accounts`, `upcomingPayments`, `categories`, `context`, `insights`, `capital` and `plans`. The optional `budget`, `subscriptions`, `goals` and `debt` blocks are the ones the design text names for customization. A layout holds each kind at most once, in the person's order, with a hidden flag; an empty or fully hidden layout is valid.

## Model inventory

Each row lists the main public types of a source file, including embedded values
and policy enums. The table does not list each source file of `Sources/VeyrandiCore`;
the source is the full inventory. Small embedded values do not require separate database tables.

| Source | Public models and values |
| --- | --- |
| [FinancialEngineRead.swift](../Sources/VeyrandiCore/Domain/Ledger/FinancialEngineRead.swift) | `FinancialEngineRead` |
| [FinancialPlanningRead.swift](../Sources/VeyrandiCore/Domain/Ledger/FinancialPlanningRead.swift) | `FinancialPlanningRecords`, `FinancialPlanningRead`, `FinancialPlanningEvaluation` |
| [LedgerBook.swift](../Sources/VeyrandiCore/Domain/Ledger/LedgerBook.swift) | `LedgerBook`, `LedgerUnitBalance` |
| [LedgerCommand.swift](../Sources/VeyrandiCore/Domain/Ledger/LedgerCommand.swift) | `LedgerCommandOperation`, `LedgerCommand`, `LedgerCommandRecord`, `LedgerTrashEntry`, `LedgerCommandApplication`, `LedgerExecutionState`, `LedgerCatalog` |
| [LedgerProjection.swift](../Sources/VeyrandiCore/Domain/Ledger/LedgerProjection.swift) | `LedgerActivityTotal`, `LedgerActivity` |
| [BudgetEvenPace.swift](../Sources/VeyrandiCore/Domain/Evaluation/Budgeting/BudgetEvenPace.swift) | `BudgetPlannedCharge`, `BudgetPaceStatus`, `BudgetEvenPace`, `BudgetPlannedPayment` |
| [DailyAllowance.swift](../Sources/VeyrandiCore/Domain/Planning/DailyAllowance.swift) | `DailyAllowanceResult`, `DailyAllowance` |
| [ForecastRun.swift](../Sources/VeyrandiCore/Domain/Planning/ForecastRun.swift) | `ForecastGap`, `ForecastSource`, `ForecastFlow`, `ForecastPoint`, `ForecastCurrencyPath`, `ForecastRun` |
| [ForecastRunRead.swift](../Sources/VeyrandiCore/Domain/Planning/ForecastRunRead.swift) | `ForecastAssumption`, `ForecastRecords`, `ForecastRead` |
| [FundingAcceptance.swift](../Sources/VeyrandiCore/Domain/Planning/FundingAcceptance.swift) | `FundingReassignment`, `FundingMutation` |
| [FundingContributions.swift](../Sources/VeyrandiCore/Domain/Planning/FundingContributions.swift) | `FundingContributionInput`, `FundingContribution`, `FundingContributionPlan` |
| [FundingProposals.swift](../Sources/VeyrandiCore/Domain/Planning/FundingProposals.swift) | `FundingRequest`, `FundingProposal`, `FundingPlan` |
| [FundingRead.swift](../Sources/VeyrandiCore/Domain/Planning/FundingRead.swift) | `FundingRead`, `FundingRecords` |
| [FundingRun.swift](../Sources/VeyrandiCore/Domain/Planning/FundingRun.swift) | `FundingGap`, `FundingBacking`, `FundingRun`, `FundingEngine` |
| [ObligationCalendar.swift](../Sources/VeyrandiCore/Domain/Planning/ObligationCalendar.swift) | `AnchoredRecurrenceTerms`, `CalendarClockAdjustment`, `CalendarSlotState`, `CalendarOverride`, `CalendarSlot`, `CalendarExpansionContext`, `ObligationCalendar` |
| [ObligationCalendarPreparation.swift](../Sources/VeyrandiCore/Domain/Planning/ObligationCalendarPreparation.swift) | `CalendarPreparationIDs`, `CalendarPreparation`, `CalendarPreparationRequest` |
| [ObligationCalendarStatus.swift](../Sources/VeyrandiCore/Domain/Planning/ObligationCalendarStatus.swift) | `ObligationSettlement`, `ObligationCalendarStatus`, `ObligationCalendarItem` |
| [ObligationCalendarSummary.swift](../Sources/VeyrandiCore/Domain/Planning/ObligationCalendarSummary.swift) | `CalendarCurrencyTotal`, `ObligationCalendarDay` |
| [AssetLots.swift](../Sources/VeyrandiCore/Domain/Capital/AssetLots.swift) | `LotBasis`, `CostLot`, `LotDisposal`, `CorporateActionKind`, `CorporateAction` |
| [Assets.swift](../Sources/VeyrandiCore/Domain/Capital/Assets.swift) | `AssetKind`, `CostBasisPolicy`, `ReturnMethod`, `AssetDefinition`, `Asset`, `PositionBasis`, `AssetPosition`, `AssetMovementKind`, `AssetMovementDefinition`, `AssetMovement`, `TradeSide`, `TradeTerms`, `Trade` |
| [Debt.swift](../Sources/VeyrandiCore/Domain/Capital/Debt.swift) | `DebtDirection`, `DebtDefinition`, `Debt`, `DebtTerms` |
| [DebtSettlements.swift](../Sources/VeyrandiCore/Domain/Capital/DebtSettlements.swift) | `DebtSettlementKind`, `DebtSettlementAmounts`, `DebtSettlement`, `StatementBasis`, `CardStatement` |
| [Deposits.swift](../Sources/VeyrandiCore/Domain/Capital/Deposits.swift) | `DepositDayCount`, `DepositInterest`, `EarlyWithdrawal`, `DepositPolicy`, `DepositAgreement`, `DepositTerms` |
| [Installments.swift](../Sources/VeyrandiCore/Domain/Planning/Installments.swift) | `InstallmentAgreement` |
| [Valuations.swift](../Sources/VeyrandiCore/Domain/Capital/Valuations.swift) | `PriceObservation` |
| [NoncashPosition.swift](../Sources/VeyrandiCore/Domain/Capital/NoncashPosition.swift) | `NoncashDirection`, `NoncashValuation`, `NoncashDefinition`, `NoncashPosition` |
| [CapitalSnapshot.swift](../Sources/VeyrandiCore/Domain/Capital/CapitalSnapshot.swift) | `CapitalSnapshotOrigin`, `CapitalSnapshot` |
| [ReviewedInvestmentAction.swift](../Sources/VeyrandiCore/Domain/Ledger/ReviewedInvestmentAction.swift) | `ReviewedInvestmentAction`, `InvestmentActionProjection` |
| [AccountBinding.swift](../Sources/VeyrandiCore/Domain/Integration/AccountBinding.swift) | `ExternalAccountBinding` |
| [AnalysisRecords.swift](../Sources/VeyrandiCore/Domain/Integration/AnalysisRecords.swift) | `AIConversation`, `AnalysisRunState`, `AnalysisRun`, `SnapshotReference`, `ContextManifest`, `ProposalTarget`, `ProposedChange`, `AnalysisProposal`, `ProposalTerms`, `UsageAmounts`, `UsageRecord` |
| [AnalysisScope.swift](../Sources/VeyrandiCore/Domain/Integration/AnalysisScope.swift) | `ServicePayer`, `AnalysisScope`, `ConsentTerms`, `ConsentScope`, `AnalysisRequest`, `AIProfile`, `ModelCapability` |
| [AutomationRecords.swift](../Sources/VeyrandiCore/Domain/Integration/AutomationRecords.swift) | `LocalizedLabel`, `AutomationActionKind`, `ActionDefinition`, `AutomationPostingPolicy`, `AutomationProfile`, `ActionBinding`, `ActionInvocation`, `ReviewState`, `ReviewCheckpoint`, `AutomationOutcomeState`, `AutomationOutcome` |
| [ConnectionRecords.swift](../Sources/VeyrandiCore/Domain/Integration/ConnectionRecords.swift) | `ServiceAuthentication`, `ServiceRoute`, `CredentialReference`, `ProviderProfile`, `SourceDataset`, `SourceAvailability`, `SourceEligibility`, `SourceCapability`, `ExternalAccountIdentity`, `FeedScope`, `FeedAcceptance`, `FeedProgress`, `FeedCheckpoint` |
| [ExperienceRecords.swift](../Sources/VeyrandiCore/Domain/Integration/ExperienceRecords.swift) | `AppLanguage`, `CalendarPreferences`, `AppSettings`, `PrivacyPreferences`, `AppearancePreference`, `PresentationPreferences`, `PersonSettings`, `DashboardBlockKind`, `DashboardBlock`, `DashboardLayout`, `EntitlementState`, `EntitlementEvidence` |
| [IdentityAccess.swift](../Sources/VeyrandiCore/Domain/Integration/IdentityAccess.swift) | `MembershipState`, `SpaceMember`, `GrantValidity`, `AccessPolicy`, `RoleGrant`, `InvitationState`, `InvitationTerms`, `SpaceInvitation` |
| [ProviderActionRecords.swift](../Sources/VeyrandiCore/Domain/Integration/ProviderActionRecords.swift) | `ProviderActionKind`, `ExternalActionState`, `ProviderActionTerms`, `ActionIntent`, `AuthorizationResult`, `ActionOutcomeEvidence` |
| [ReminderRecords.swift](../Sources/VeyrandiCore/Domain/Integration/ReminderRecords.swift) | `ReminderTimeOfDay`, `ReminderSchedule`, `ReminderTopic`, `ReminderDefinition`, `ReminderDeliveryState`, `ReminderOccurrence`, `ReminderOccurrenceKey`, `ReminderDelivery` |
| [ResolvedContextInput.swift](../Sources/VeyrandiCore/Domain/Integration/ResolvedContextInput.swift) | `ResolvedContextInput` |
| [SecurityRecords.swift](../Sources/VeyrandiCore/Domain/Integration/SecurityRecords.swift) | `ProtectedPayload`, `DeviceAccessState`, `DeviceAuthorization`, `KeyEpochState`, `SpaceKeyEpoch`, `KeyRecipient`, `KeyRecipientRecord`, `KeyGrantTerms`, `KeyGrant`, `EnvelopeDescriptor`, `EncryptedEnvelope`, `RecoveryDescriptor`, `ReplicaCheckpoint`, `SyncConflict` |
| [StatisticsRecords.swift](../Sources/VeyrandiCore/Domain/Integration/StatisticsRecords.swift) | `ComparisonMetric`, `PopulationBasis`, `ComparisonDefinition`, `ComparisonProfile`, `StatisticalProvenance`, `FormulaValue`, `FormulaInput`, `StatisticalObservation`, `FactPrecision`, `FactResult`, `SavedFact` |
| [TransferRecords.swift](../Sources/VeyrandiCore/Domain/Integration/TransferRecords.swift) | `RecordFamily`, `CoverageManifest`, `ExportPurpose`, `ExportDestination`, `TransferState`, `ExportJob`, `ExportDefinition`, `EncryptedArchiveDescriptor`, `RestoreMode`, `RestoreSelection`, `RestoreReview` |
| [AccountModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/AccountModels.swift) | `AccountType`, `AccountInclusionPolicy`, `Account`, `AccountUnit`, `AccountOpening`, `BalanceBasis`, `LedgerBalance` |
| [CaptureModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/CaptureModels.swift) | `DraftCandidate`, `DraftValidationIssue`, `DraftState`, `Draft`, `ImportMapping`, `ImportExpenseSign`, `ImportCommitPolicy`, `ImportRowState`, `ImportRow`, `ImportSourceIdentity`, `ImportBatchConfiguration`, `ImportBatch`, `MatchOutcome`, `MatchDecision` |
| [ClassificationModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift) | `CategoryApplicability`, `Category`, `Tag`, `CounterpartyRole`, `Counterparty`, `CounterpartyAlias`, `ClassificationSplit`, `ClassificationTarget`, `TagLink`, `RuleCondition`, `RuleAction`, `ClassificationRule`, `EntryTemplate` |
| [CommandRecoveryModels.swift](../Sources/VeyrandiCore/Domain/Ledger/CommandRecoveryModels.swift) | `LedgerEntityReference`, `ExpectedLedgerRevision`, `CommandIdentity`, `CommandOutcome`, `CommandResult`, `TrashGroup`, `LedgerRevisionSnapshot`, `DetailedRevisionChange`, `RevisionRecord` |
| [CrossSpaceTransfer.swift](../Sources/VeyrandiCore/Domain/Records/Journal/CrossSpaceTransfer.swift) | `CrossSpaceTransferState`, `TransferSide`, `CrossSpaceDisclosure`, `CrossSpaceTransferTerms`, `CrossSpaceTransfer` |
| [DraftReviewDetails.swift](../Sources/VeyrandiCore/Domain/Records/Journal/DraftReviewDetails.swift) | `DraftAssociations`, `DraftReviewDetails`, `DraftReview` |
| [EvidenceModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/EvidenceModels.swift) | `EvidenceSourceKind`, `EvidenceStatus`, `ExternalEvidenceIdentity`, `EvidenceDateRoles`, `EvidenceObservation`, `SourceEvidence`, `EvidenceRelation`, `EvidenceLink`, `AttachmentRetention`, `AttachmentDescriptor`, `Attachment`, `AttachmentLink` |
| [LedgerEvent.swift](../Sources/VeyrandiCore/Domain/Records/Journal/LedgerEvent.swift) | `ComponentPurpose`, `EventComponent`, `AccountMovement`, `TransferDirection`, `TransferTopology`, `LedgerEventAnnotations`, `LedgerEventContent`, `LedgerEvent` |
| [ReconciliationModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/ReconciliationModels.swift) | `LedgerDateBasis`, `ReconciliationBasis`, `Reconciliation` |
| [RefundModels.swift](../Sources/VeyrandiCore/Domain/Records/Journal/RefundModels.swift) | `RefundCoverageBasis`, `RefundAllocation`, `RefundLink` |
| [BillSettlementCalculation.swift](../Sources/VeyrandiCore/Domain/Life/BillSettlementCalculation.swift) | `BillSettlementKind`, `BillSettlement`, `BillParties`, `BillCalculationRead`, `BillParticipantSummary`, `BillSummary` |
| [ManualTaxRule.swift](../Sources/VeyrandiCore/Domain/Life/ManualTaxRule.swift) | `ManualTaxMethod`, `ManualTaxRule` |
| [CalculationSnapshots.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationSnapshots.swift) | `CalculationKind`, `CalculationDateBasis`, `CalculationDateScope`, `CalculationQuery`, `CalculationDefinition`, `CalculationInputValue`, `CalculationInputRevision`, `CalculationCoverage`, `CalculationValue`, `CalculationResult`, `CalculationSnapshot` |
| [Contexts.swift](../Sources/VeyrandiCore/Domain/Planning/ContextLink.swift) | `ContextKind`, `ContextDefinition`, `Context`, `ContextTarget`, `ContextAttribution`, `ContextLink`, `GeoLocation`, `Place` |
| [Habits.swift](../Sources/VeyrandiCore/Domain/Life/Habits.swift) | `HabitRule`, `HabitOutcome`, `HabitOccurrence` |
| [Shopping.swift](../Sources/VeyrandiCore/Domain/Life/Shopping.swift) | `ShoppingList`, `ShoppingPricing`, `ShoppingItemDefinition`, `ShoppingItem` |
| [SplitBills.swift](../Sources/VeyrandiCore/Domain/Life/SplitBills.swift) | `SplitBill`, `BillParticipant`, `BillShareDefinition`, `BillShare` |
| [Warranties.swift](../Sources/VeyrandiCore/Domain/Life/Warranties.swift) | `OwnedItemDefinition`, `OwnedItem`, `WarrantyCoverage`, `WarrantyTerms` |
| [Work.swift](../Sources/VeyrandiCore/Domain/Life/Work.swift) | `PayBasis`, `PayAdjustments`, `Job`, `PayTerms`, `PayDefinition`, `ShiftTiming`, `Shift`, `WorkEstimate` |
| [Budgets.swift](../Sources/VeyrandiCore/Domain/Planning/Budgets.swift) | `BudgetMode`, `RolloverMode`, `BudgetRollover`, `BudgetDefinition`, `Budget`, `BudgetPeriodDefinition`, `BudgetPeriod`, `BudgetSelection`, `BudgetRule`, `SavingsGoal` |
| [CostComponents.swift](../Sources/VeyrandiCore/Domain/Planning/CostComponents.swift) | `CostKind`, `CostPricing`, `CostDefinition`, `CostComponent`, `EstimateBasis`, `EstimateRevision` |
| [Funding.swift](../Sources/VeyrandiCore/Domain/Planning/Funding.swift) | `FundingPurpose`, `ContributionPolicy`, `FundingDefinition`, `FundingTarget`, `FundingSource`, `FundingAssignment`, `FundingAllocation`, `FundingUseKind`, `FundingUse`, `FundingAvailability` |
| [Obligations.swift](../Sources/VeyrandiCore/Domain/Planning/Obligations.swift) | `ObligationDirection`, `ObligationOwner`, `ObligationTerms`, `Obligation`, `CoverageAmounts`, `PaidCoverage`, `CoverageValidation` |
| [PlanPayments.swift](../Sources/VeyrandiCore/Domain/Planning/PlanPayments.swift) | `MilestoneStatus`, `PaymentStage`, `Milestone`, `PlanActualLink`, `DepositExposureAmounts`, `DepositExposure`, `ScenarioAssumption`, `Scenario` |
| [PlannedSpending.swift](../Sources/VeyrandiCore/Domain/Planning/PlannedSpending.swift) | `PlanKind`, `PlanStatus`, `PlanDefinition`, `PlannedSpending`, `EstimateRange`, `PlanVariant`, `PlanVariantGroup` |
| [Recurrence.swift](../Sources/VeyrandiCore/Domain/Planning/Recurrence.swift) | `RecurrenceSchedule`, `MissingDayPolicy`, `ScheduleClock`, `RecurrenceSettings`, `RecurrenceTerms`, `RecurrenceRule`, `OccurrenceKey`, `OccurrenceOutcome`, `Occurrence` |
| [Subscriptions.swift](../Sources/VeyrandiCore/Domain/Planning/Subscriptions.swift) | `Subscription`, `SubscriptionTerms`, `ServiceIntervalKind`, `ServiceInterval` |
| [Currency.swift](../Sources/VeyrandiCore/Domain/Primitives/Currency.swift) | `Currency` |
| [CurrencyCatalog.swift](../Sources/VeyrandiCore/Domain/Primitives/CurrencyCatalog.swift) | `CurrencyCatalog` (internal pinned fiat codes and minor units) |
| [DateRoles.swift](../Sources/VeyrandiCore/Domain/Primitives/DateRoles.swift) | `LocalTime`, `CapturedLocalEvent`, `BankDateRoles`, `DateRoles` |
| [DecimalCoefficient.swift](../Sources/VeyrandiCore/Domain/Primitives/DecimalCoefficient.swift) | `DecimalCoefficient` (internal exact decimal arithmetic) |
| [DomainValidationError.swift](../Sources/VeyrandiCore/Domain/Primitives/DomainValidationError.swift) | `DomainValidationError` |
| [DomainText.swift](../Sources/VeyrandiCore/Domain/Primitives/DomainText.swift) | `DomainText` (internal label validation) |
| [EntityPointer.swift](../Sources/VeyrandiCore/Domain/Primitives/EntityPointer.swift) | `DomainEntity`, `EntityPointer` |
| [ExactDecimal.swift](../Sources/VeyrandiCore/Domain/Primitives/ExactDecimal.swift) | `ExactDecimal` |
| [FinancialDate.swift](../Sources/VeyrandiCore/Domain/Primitives/FinancialDate.swift) | `FinancialDate`, `FinancialDateRange` |
| [Money.swift](../Sources/VeyrandiCore/Domain/Primitives/Money.swift) | `Money` |
| [MoneyAllocation.swift](../Sources/VeyrandiCore/Domain/Primitives/MoneyAllocation.swift) | `WeightedShare`, `AllocatedShare`, `MoneyAllocator` |
| [RecordMetadata.swift](../Sources/VeyrandiCore/Domain/Primitives/RecordMetadata.swift) | `LifecycleState`, `RecordMetadata` |
| [Space.swift](../Sources/VeyrandiCore/Domain/Primitives/Space.swift) | `SpaceMode`, `Space`, `LocalIdentity`, `AccessRevision`, `SpacePermission` |
| [TypedIdentity.swift](../Sources/VeyrandiCore/Domain/Primitives/TypedIdentity.swift) | `EntityID`, `ScopedReference`, `Revision` |
| [DecimalQuantization.swift](../Sources/VeyrandiCore/Domain/Primitives/DecimalQuantization.swift) | `DecimalRounding`, `DecimalQuantization` |
| [ExchangeRateModels.swift](../Sources/VeyrandiCore/Domain/Numerics/ExchangeRateModels.swift) | `ExchangeRateBasis`, `CurrencyPair`, `RateProvenance` |
| [ExactQuantity.swift](../Sources/VeyrandiCore/Domain/Numerics/ExactQuantity.swift) | `ExactQuantity`, `ExactRatio` |
| [ExactRational.swift](../Sources/VeyrandiCore/Domain/Numerics/ExactRational.swift) | `ExactRational` |
| [MoneyCalculations.swift](../Sources/VeyrandiCore/Domain/Numerics/MoneyCalculations.swift) | `MoneyCalculations`, `QuantizedMoney` |
| [NumericUnits.swift](../Sources/VeyrandiCore/Domain/Numerics/NumericUnits.swift) | `DurationUnit`, `CountUnit`, `AssetUnit`, `NumericUnit` |
| [QuantityInterval.swift](../Sources/VeyrandiCore/Domain/Numerics/QuantityInterval.swift) | `QuantityInterval`, `QuantizedQuantityInterval` |
| [QuantizedDecimal.swift](../Sources/VeyrandiCore/Domain/Numerics/QuantizedDecimal.swift) | `QuantizedDecimal` |
| [RationalInterval.swift](../Sources/VeyrandiCore/Domain/Numerics/RationalInterval.swift) | `RationalInterval`, `QuantizedInterval` |
| [CalculationBasis.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationBasis.swift) | `CalculationDateEligibility`, `CalculationBasis` |
| [CalculationDatum.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationDatum.swift) | `CalculationDatum` |
| [CalculationEvaluation.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationEvaluation.swift) | `CalculationEvaluation` |
| [CalculationEvaluator.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationEvaluator.swift) | `CalculationTraceStep`, `CalculationEvaluator` |
| [CalculationProgram.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationProgram.swift) | `CalculationStepID`, `CalculationOperand`, `CalculationSumPolicy`, `CalculationOperation`, `CalculationInstruction`, `CalculationProgramLimits`, `CalculationProgram` |
| [PriceBasis.swift](../Sources/VeyrandiCore/Domain/Calculation/PriceBasis.swift) | `PriceOrigin`, `PriceBasis` |
| [CalculationReadBasis.swift](../Sources/VeyrandiCore/Domain/Calculation/CalculationReadBasis.swift) | `CalculationReadBasis`, `CalculationProvenance`, `FinancialDomain`, `CalculationDisclosure` |
| [ResolvedCalculationInput.swift](../Sources/VeyrandiCore/Domain/Calculation/ResolvedCalculationInput.swift) | `CalculationFieldKey`, `CalculationGap`, `ResolvedCalculationInput`, `CalculationInputDetails` |
| [AnalyticScalar.swift](../Sources/VeyrandiCore/Domain/Analytics/AnalyticScalar.swift) | `AnalyticError`, `AnalyticScalar` |
| [BracketedRootSolver.swift](../Sources/VeyrandiCore/Domain/Analytics/BracketedRootSolver.swift) | `BracketedRootSolver` |
| [NumericalEstimate.swift](../Sources/VeyrandiCore/Domain/Analytics/NumericalEstimate.swift) | `NumericalInterval`, `NumericalEstimate` |
| [NumericalTolerance.swift](../Sources/VeyrandiCore/Domain/Analytics/NumericalTolerance.swift) | `NumericalTolerance` |
| [RootEstimate.swift](../Sources/VeyrandiCore/Domain/Analytics/RootEstimate.swift) | `RootConvergence`, `RootAssumption`, `RootFailureEvidence`, `RootEstimate` |

## Life record rules

Context shares follow two rules. A financial report accepts partial shares: `ContextReportAllocation` only requires that the shares of one event do not exceed its component total, so a context view can cover a part of an event. A caller that claims a fully apportioned event calls `ContextLink.validateFullyApportioned`: the effective shares must come from distinct contexts and sum to exactly the available amount.

Some life records only link to other records by reference: `ShoppingList.checkout`, `Job.incomeComponents`, `OwnedItem` purchase and asset position, and the `Job` of a `WorkEstimate`. Their constructors check the space of each reference and nothing else. The existence, state and type of the target are checked by command validation and by the calculations that read the link.

Three results carry fields that older inventories lack. `BillSummary.receivedTotal` and `forgivenTotal` report the settled non-personal shares, `HabitSummary.upcoming` counts slots after the cutoff, and `ShiftTiming.paidMilliseconds` stores paid time as whole milliseconds. [Remaining financial calculations](remaining-financial-calculations.md) states the rules.

## Runtime limits and verification

Core includes pure ledger execution, obligation expansion, forecasting, funding
and the [complete financial calculation runtime](remaining-financial-calculations.md).
These APIs cover planning, capital, analytics, reports and life tools. Results
retain typed reads, exact quantities, scoped revisions and explicit coverage.
Pure acceptance returns a replacement read; an adapter must save it atomically.

Core does not persist, encrypt data, synchronize with iCloud, call providers or
implement financial UI. Domain records do not conform to `Codable`; future
current-format adapters must construct validated records. No migration or legacy
adapter exists. The table above lists the original record surface; the runtime
inventory names the implemented calculation families and their additional inputs.

Unit tests exercise public constructors, relationship checks and pure results,
including invalid and missing inputs. The implementation change records observed
red/green cycles, aggregate checks, static analysis and the complete Simulator
suite in its pull request evidence. Existing UI, e2e and screenshot tests still cover
the shell, not future financial workflows. No physical device, signing, paid
service or external financial connection is part of this validation.

## Checks

[Rules and their checks](rules.md) maps the rules of this document to these checks:
[`core-device-clock`](rules.md#source-rules), [`core-codable`](rules.md#source-rules).
