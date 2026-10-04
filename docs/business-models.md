# Business model implementation

Status: implemented Core values, records and calculation foundation, 2026-10-04. This inventory maps the
accepted [logical model](data-model.md) and [business rules](domain-model.md) to
public Swift types. All types use the existing `CostOfLifeCore` package target.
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
checked Foundation arithmetic. Repeating exact division fails with
`precisionLoss`. Half-even rounding is explicit. `MoneyAllocator` uses the largest
remainder method and stable recipient-ID ties to preserve minor units. There is
no product amount ceiling; finite representation limits fail explicitly. Currency
codes use the Foundation ISO inventory with non-fiat metal, fund and test units
excluded. Historical fiat codes remain valid for dated records. The selected
minor-unit metadata must be consistent in an accepted currency catalog; a currency
code cannot create two units of the same account.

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
`TrashGroup` recovery window is exactly 30 UTC days. Detailed revision payloads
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

## Model inventory

Each row lists all public types in that source file, including embedded values
and policy enums. Every durable record named in the logical model has a code
entry. Small embedded values do not require separate database tables.

| Source | Public models and values |
| --- | --- |
| [FinancialEngineRead.swift](../Sources/CostOfLifeCore/Domain/Calculation/FinancialEngineRead.swift) | `FinancialEngineRead` |
| [FinancialPlanningRead.swift](../Sources/CostOfLifeCore/Domain/Calculation/FinancialPlanningRead.swift) | `FinancialPlanningRecords`, `FinancialPlanningRead`, `FinancialPlanningEvaluation` |
| [LedgerBook.swift](../Sources/CostOfLifeCore/Domain/Ledger/LedgerBook.swift) | `LedgerBook`, `LedgerUnitBalance` |
| [LedgerCommand.swift](../Sources/CostOfLifeCore/Domain/Ledger/LedgerCommand.swift) | `LedgerCommandOperation`, `LedgerCommand`, `LedgerCommandRecord`, `LedgerTrashEntry`, `LedgerCommandApplication`, `LedgerExecutionState`, `LedgerCatalog` |
| [LedgerProjection.swift](../Sources/CostOfLifeCore/Domain/Ledger/LedgerProjection.swift) | `LedgerActivityTotal`, `LedgerActivity` |
| [DailyAllowance.swift](../Sources/CostOfLifeCore/Domain/Planning/DailyAllowance.swift) | `DailyAllowanceResult`, `DailyAllowance` |
| [ForecastRun.swift](../Sources/CostOfLifeCore/Domain/Planning/ForecastRun.swift) | `ForecastGap`, `ForecastSource`, `ForecastFlow`, `ForecastPoint`, `ForecastCurrencyPath`, `ForecastRun` |
| [ForecastRunRead.swift](../Sources/CostOfLifeCore/Domain/Planning/ForecastRunRead.swift) | `ForecastAssumption`, `ForecastRecords`, `ForecastRead` |
| [FundingAcceptance.swift](../Sources/CostOfLifeCore/Domain/Planning/FundingAcceptance.swift) | `FundingReassignment`, `FundingMutation` |
| [FundingContributions.swift](../Sources/CostOfLifeCore/Domain/Planning/FundingContributions.swift) | `FundingContributionInput`, `FundingContribution`, `FundingContributionPlan` |
| [FundingProposals.swift](../Sources/CostOfLifeCore/Domain/Planning/FundingProposals.swift) | `FundingRequest`, `FundingProposal`, `FundingPlan` |
| [FundingRead.swift](../Sources/CostOfLifeCore/Domain/Planning/FundingRead.swift) | `FundingRead`, `FundingRecords` |
| [FundingRun.swift](../Sources/CostOfLifeCore/Domain/Planning/FundingRun.swift) | `FundingGap`, `FundingBacking`, `FundingRun`, `FundingEngine` |
| [ObligationCalendar.swift](../Sources/CostOfLifeCore/Domain/Planning/ObligationCalendar.swift) | `AnchoredRecurrenceTerms`, `CalendarClockAdjustment`, `CalendarSlotState`, `CalendarOverride`, `CalendarSlot`, `CalendarExpansionContext`, `ObligationCalendar` |
| [ObligationCalendarPreparation.swift](../Sources/CostOfLifeCore/Domain/Planning/ObligationCalendarPreparation.swift) | `CalendarPreparationIDs`, `CalendarPreparation`, `CalendarPreparationRequest` |
| [ObligationCalendarStatus.swift](../Sources/CostOfLifeCore/Domain/Planning/ObligationCalendarStatus.swift) | `ObligationSettlement`, `ObligationCalendarStatus`, `ObligationCalendarItem` |
| [ObligationCalendarSummary.swift](../Sources/CostOfLifeCore/Domain/Planning/ObligationCalendarSummary.swift) | `CalendarCurrencyTotal`, `ObligationCalendarDay` |
| [AssetLots.swift](../Sources/CostOfLifeCore/Domain/Capital/AssetLots.swift) | `LotBasis`, `CostLot`, `LotDisposal`, `CorporateActionKind`, `CorporateAction` |
| [Assets.swift](../Sources/CostOfLifeCore/Domain/Capital/Assets.swift) | `AssetKind`, `CostBasisPolicy`, `ReturnMethod`, `AssetDefinition`, `Asset`, `PositionBasis`, `AssetPosition`, `AssetMovementKind`, `AssetMovementDefinition`, `AssetMovement`, `TradeSide`, `TradeTerms`, `Trade` |
| [Debt.swift](../Sources/CostOfLifeCore/Domain/Capital/Debt.swift) | `DebtDirection`, `DebtDefinition`, `Debt`, `DebtTerms` |
| [DebtSettlements.swift](../Sources/CostOfLifeCore/Domain/Capital/DebtSettlements.swift) | `DebtSettlementKind`, `DebtSettlementAmounts`, `DebtSettlement`, `StatementBasis`, `CardStatement` |
| [Deposits.swift](../Sources/CostOfLifeCore/Domain/Capital/Deposits.swift) | `DepositDayCount`, `DepositInterest`, `EarlyWithdrawal`, `DepositPolicy`, `DepositAgreement`, `DepositTerms` |
| [Installments.swift](../Sources/CostOfLifeCore/Domain/Capital/Installments.swift) | `InstallmentAgreement` |
| [Valuations.swift](../Sources/CostOfLifeCore/Domain/Capital/Valuations.swift) | `PriceOrigin`, `PriceBasis`, `PriceObservation`, `ValuationInput` |
| [AccountBinding.swift](../Sources/CostOfLifeCore/Domain/Integration/AccountBinding.swift) | `ExternalAccountBinding` |
| [AnalysisRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/AnalysisRecords.swift) | `AIConversation`, `AnalysisRunState`, `AnalysisRun`, `SnapshotReference`, `ContextManifest`, `ProposalTarget`, `ProposedChange`, `AnalysisProposal`, `ProposalTerms`, `UsageAmounts`, `UsageRecord` |
| [AnalysisScope.swift](../Sources/CostOfLifeCore/Domain/Integration/AnalysisScope.swift) | `FinancialDomain`, `ServicePayer`, `AnalysisScope`, `ConsentTerms`, `ConsentScope`, `AnalysisRequest`, `AIProfile`, `ModelCapability` |
| [AutomationRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/AutomationRecords.swift) | `LocalizedLabel`, `AutomationActionKind`, `ActionDefinition`, `AutomationPostingPolicy`, `AutomationProfile`, `ActionBinding`, `ActionInvocation`, `ReviewState`, `ReviewCheckpoint`, `AutomationOutcomeState`, `AutomationOutcome` |
| [ConnectionRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/ConnectionRecords.swift) | `ServiceAuthentication`, `ServiceRoute`, `CredentialReference`, `ProviderProfile`, `SourceDataset`, `SourceAvailability`, `SourceEligibility`, `SourceCapability`, `ExternalAccountIdentity`, `FeedScope`, `FeedAcceptance`, `FeedProgress`, `FeedCheckpoint` |
| [ExperienceRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/ExperienceRecords.swift) | `AppLanguage`, `TargetMarket`, `CalendarPreferences`, `AppSettings`, `PrivacyPreferences`, `AppearancePreference`, `PresentationPreferences`, `PersonSettings`, `DashboardBlockKind`, `DashboardBlock`, `DashboardLayout`, `EntitlementState`, `EntitlementEvidence` |
| [IdentityAccess.swift](../Sources/CostOfLifeCore/Domain/Integration/IdentityAccess.swift) | `LocalIdentity`, `SpacePermission`, `MembershipState`, `SpaceMember`, `GrantValidity`, `AccessRevision`, `AccessPolicy`, `RoleGrant`, `InvitationState`, `InvitationTerms`, `SpaceInvitation` |
| [ProviderActionRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/ProviderActionRecords.swift) | `ProviderActionKind`, `ExternalActionState`, `ProviderActionTerms`, `ActionIntent`, `AuthorizationResult`, `ActionOutcomeEvidence` |
| [ReminderRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/ReminderRecords.swift) | `ReminderSchedule`, `ReminderDefinition`, `ReminderDeliveryState`, `ReminderDelivery` |
| [ResolvedContextInput.swift](../Sources/CostOfLifeCore/Domain/Integration/ResolvedContextInput.swift) | `ResolvedContextInput` |
| [SecurityRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/SecurityRecords.swift) | `ProtectedPayload`, `DeviceAccessState`, `DeviceAuthorization`, `KeyEpochState`, `SpaceKeyEpoch`, `KeyRecipient`, `KeyRecipientRecord`, `KeyGrantTerms`, `KeyGrant`, `EnvelopeDescriptor`, `EncryptedEnvelope`, `RecoveryDescriptor`, `ReplicaCheckpoint`, `SyncConflict` |
| [StatisticsRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/StatisticsRecords.swift) | `ComparisonMetric`, `PopulationBasis`, `ComparisonDefinition`, `ComparisonProfile`, `StatisticalProvenance`, `FormulaValue`, `FormulaInput`, `StatisticalObservation`, `FactPrecision`, `FactResult`, `SavedFact` |
| [TransferRecords.swift](../Sources/CostOfLifeCore/Domain/Integration/TransferRecords.swift) | `RecordFamily`, `CoverageManifest`, `ExportPurpose`, `ExportDestination`, `TransferState`, `ExportJob`, `ExportDefinition`, `EncryptedArchiveDescriptor`, `RestoreMode`, `RestoreSelection`, `RestoreReview` |
| [AccountModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/AccountModels.swift) | `AccountType`, `AccountInclusionPolicy`, `Account`, `AccountUnit`, `AccountOpening`, `BalanceBasis`, `LedgerBalance` |
| [CaptureModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/CaptureModels.swift) | `DraftCandidate`, `DraftValidationIssue`, `DraftState`, `Draft`, `ImportMapping`, `ImportExpenseSign`, `ImportCommitPolicy`, `ImportRowState`, `ImportRow`, `ImportSourceIdentity`, `ImportBatchConfiguration`, `ImportBatch`, `MatchOutcome`, `MatchDecision` |
| [ClassificationModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/ClassificationModels.swift) | `CategoryApplicability`, `Category`, `Tag`, `CounterpartyRole`, `Counterparty`, `CounterpartyAlias`, `ClassificationSplit`, `ClassificationTarget`, `TagLink`, `RuleCondition`, `RuleAction`, `ClassificationRule`, `EntryTemplate` |
| [CommandRecoveryModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/CommandRecoveryModels.swift) | `LedgerEntityReference`, `ExpectedLedgerRevision`, `CommandIdentity`, `CommandOutcome`, `CommandResult`, `TrashGroup`, `LedgerRevisionSnapshot`, `DetailedRevisionChange`, `RevisionRecord` |
| [CrossSpaceTransfer.swift](../Sources/CostOfLifeCore/Domain/Ledger/CrossSpaceTransfer.swift) | `CrossSpaceTransferState`, `TransferSide`, `CrossSpaceDisclosure`, `CrossSpaceTransferTerms`, `CrossSpaceTransfer` |
| [DraftReviewDetails.swift](../Sources/CostOfLifeCore/Domain/Ledger/DraftReviewDetails.swift) | `DraftAssociations`, `DraftReviewDetails`, `DraftReview` |
| [EvidenceModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/EvidenceModels.swift) | `EvidenceSourceKind`, `EvidenceStatus`, `ExternalEvidenceIdentity`, `EvidenceDateRoles`, `EvidenceObservation`, `SourceEvidence`, `EvidenceRelation`, `EvidenceLink`, `AttachmentRetention`, `AttachmentDescriptor`, `Attachment`, `AttachmentLink` |
| [ExchangeRateModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/ExchangeRateModels.swift) | `ExchangeRateBasis`, `CurrencyPair`, `RateProvenance` |
| [LedgerEvent.swift](../Sources/CostOfLifeCore/Domain/Ledger/LedgerEvent.swift) | `ComponentPurpose`, `EventComponent`, `AccountMovement`, `TransferDirection`, `TransferTopology`, `LedgerEventAnnotations`, `LedgerEventContent`, `LedgerEvent` |
| [ReconciliationModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/ReconciliationModels.swift) | `LedgerDateBasis`, `ReconciliationBasis`, `Reconciliation` |
| [RefundModels.swift](../Sources/CostOfLifeCore/Domain/Ledger/RefundModels.swift) | `RefundCoverageBasis`, `RefundAllocation`, `RefundLink` |
| [Business.swift](../Sources/CostOfLifeCore/Domain/Life/Business.swift) | `BusinessPurpose`, `BusinessAllocation`, `BusinessAllocationDefinition`, `ManualTaxMethod`, `ManualTaxRule` |
| [CalculationSnapshots.swift](../Sources/CostOfLifeCore/Domain/Life/CalculationSnapshots.swift) | `CalculationKind`, `CalculationDateBasis`, `CalculationDateScope`, `CalculationQuery`, `CalculationDefinition`, `CalculationInputValue`, `CalculationInputRevision`, `CalculationCoverage`, `CalculationValue`, `CalculationResult`, `CalculationSnapshot` |
| [Contexts.swift](../Sources/CostOfLifeCore/Domain/Life/Contexts.swift) | `ContextKind`, `ContextDefinition`, `Context`, `ContextTarget`, `ContextAttribution`, `ContextLink`, `GeoLocation`, `Place` |
| [Habits.swift](../Sources/CostOfLifeCore/Domain/Life/Habits.swift) | `HabitRule`, `HabitOutcome`, `HabitOccurrence` |
| [Shopping.swift](../Sources/CostOfLifeCore/Domain/Life/Shopping.swift) | `ShoppingList`, `ShoppingPricing`, `ShoppingItemDefinition`, `ShoppingItem` |
| [SplitBills.swift](../Sources/CostOfLifeCore/Domain/Life/SplitBills.swift) | `SplitBill`, `BillParticipant`, `BillShareDefinition`, `BillShare` |
| [Warranties.swift](../Sources/CostOfLifeCore/Domain/Life/Warranties.swift) | `OwnedItemDefinition`, `OwnedItem`, `WarrantyCoverage`, `WarrantyTerms` |
| [Work.swift](../Sources/CostOfLifeCore/Domain/Life/Work.swift) | `PayBasis`, `PayAdjustments`, `Job`, `PayTerms`, `PayDefinition`, `ShiftTiming`, `Shift`, `WorkEstimate` |
| [Budgets.swift](../Sources/CostOfLifeCore/Domain/Planning/Budgets.swift) | `BudgetMode`, `RolloverMode`, `BudgetRollover`, `BudgetDefinition`, `Budget`, `BudgetPeriodDefinition`, `BudgetPeriod`, `BudgetSelection`, `BudgetRule`, `SavingsGoal` |
| [CostComponents.swift](../Sources/CostOfLifeCore/Domain/Planning/CostComponents.swift) | `CostKind`, `CostPricing`, `CostDefinition`, `CostComponent`, `EstimateBasis`, `EstimateRevision` |
| [Funding.swift](../Sources/CostOfLifeCore/Domain/Planning/Funding.swift) | `FundingPurpose`, `ContributionPolicy`, `FundingDefinition`, `FundingTarget`, `FundingSource`, `FundingAssignment`, `FundingAllocation`, `FundingUseKind`, `FundingUse`, `FundingAvailability` |
| [Obligations.swift](../Sources/CostOfLifeCore/Domain/Planning/Obligations.swift) | `ObligationDirection`, `ObligationOwner`, `ObligationTerms`, `Obligation`, `CoverageAmounts`, `PaidCoverage`, `CoverageValidation` |
| [PlanPayments.swift](../Sources/CostOfLifeCore/Domain/Planning/PlanPayments.swift) | `MilestoneStatus`, `PaymentStage`, `Milestone`, `PlanActualLink`, `DepositExposureAmounts`, `DepositExposure`, `ScenarioAssumption`, `Scenario` |
| [PlannedSpending.swift](../Sources/CostOfLifeCore/Domain/Planning/PlannedSpending.swift) | `PlanKind`, `PlanStatus`, `PlanDefinition`, `PlannedSpending`, `EstimateRange`, `PlanVariant`, `PlanVariantGroup` |
| [Recurrence.swift](../Sources/CostOfLifeCore/Domain/Planning/Recurrence.swift) | `RecurrenceSchedule`, `MissingDayPolicy`, `DuePostingPolicy`, `ScheduleClock`, `RecurrenceSettings`, `RecurrenceTerms`, `RecurrenceRule`, `OccurrenceKey`, `OccurrenceOutcome`, `Occurrence` |
| [Subscriptions.swift](../Sources/CostOfLifeCore/Domain/Planning/Subscriptions.swift) | `Subscription`, `SubscriptionTerms`, `ServiceIntervalKind`, `ServiceInterval` |
| [Currency.swift](../Sources/CostOfLifeCore/Domain/Primitives/Currency.swift) | `Currency` |
| [DateRoles.swift](../Sources/CostOfLifeCore/Domain/Primitives/DateRoles.swift) | `LocalTime`, `CapturedLocalEvent`, `BankDateRoles`, `DateRoles` |
| [DomainValidationError.swift](../Sources/CostOfLifeCore/Domain/Primitives/DomainValidationError.swift) | `DomainValidationError` |
| [EntityPointer.swift](../Sources/CostOfLifeCore/Domain/Primitives/EntityPointer.swift) | `DomainEntity`, `EntityPointer` |
| [ExactDecimal.swift](../Sources/CostOfLifeCore/Domain/Primitives/ExactDecimal.swift) | `ExactDecimal` |
| [FinancialDate.swift](../Sources/CostOfLifeCore/Domain/Primitives/FinancialDate.swift) | `FinancialDate`, `FinancialDateRange` |
| [Money.swift](../Sources/CostOfLifeCore/Domain/Primitives/Money.swift) | `Money` |
| [MoneyAllocation.swift](../Sources/CostOfLifeCore/Domain/Primitives/MoneyAllocation.swift) | `WeightedShare`, `AllocatedShare`, `MoneyAllocator` |
| [RecordMetadata.swift](../Sources/CostOfLifeCore/Domain/Primitives/RecordMetadata.swift) | `LifecycleState`, `RecordMetadata`, `SpaceMode`, `Space` |
| [TypedIdentity.swift](../Sources/CostOfLifeCore/Domain/Primitives/TypedIdentity.swift) | `EntityID`, `ScopedReference`, `Revision` |
| [DecimalQuantization.swift](../Sources/CostOfLifeCore/Domain/Numerics/DecimalQuantization.swift) | `DecimalRounding`, `DecimalQuantization`, `NumericResultPolicy` |
| [ExactQuantity.swift](../Sources/CostOfLifeCore/Domain/Numerics/ExactQuantity.swift) | `ExactQuantity`, `ExactRatio` |
| [ExactRational.swift](../Sources/CostOfLifeCore/Domain/Numerics/ExactRational.swift) | `ExactRational` |
| [MoneyCalculations.swift](../Sources/CostOfLifeCore/Domain/Numerics/MoneyCalculations.swift) | `MoneyCalculations` |
| [NumericUnits.swift](../Sources/CostOfLifeCore/Domain/Numerics/NumericUnits.swift) | `DurationUnit`, `CountUnit`, `NumericUnit` |
| [QuantityInterval.swift](../Sources/CostOfLifeCore/Domain/Numerics/QuantityInterval.swift) | `QuantityInterval`, `QuantizedQuantityInterval` |
| [QuantizedDecimal.swift](../Sources/CostOfLifeCore/Domain/Numerics/QuantizedDecimal.swift) | `QuantizedDecimal` |
| [QuantizedMoney.swift](../Sources/CostOfLifeCore/Domain/Numerics/QuantizedMoney.swift) | `QuantizedMoney` |
| [RationalInterval.swift](../Sources/CostOfLifeCore/Domain/Numerics/RationalInterval.swift) | `RationalInterval`, `QuantizedInterval` |
| [CalculationBasis.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationBasis.swift) | `CalculationDateEligibility`, `CalculationBasis` |
| [CalculationDatum.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationDatum.swift) | `CalculationDatum` |
| [CalculationEvaluation.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationEvaluation.swift) | `CalculationEvaluation` |
| [CalculationEvaluator.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationEvaluator.swift) | `CalculationTraceStep`, `CalculationEvaluator` |
| [CalculationProgram.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationProgram.swift) | `CalculationStepID`, `CalculationOperand`, `CalculationSumPolicy`, `CalculationOperation`, `CalculationInstruction`, `CalculationProgramLimits`, `CalculationProgram` |
| [CalculationReadBasis.swift](../Sources/CostOfLifeCore/Domain/Calculation/CalculationReadBasis.swift) | `CalculationReadBasis`, `CalculationProvenance`, `CalculationDisclosure` |
| [ResolvedCalculationInput.swift](../Sources/CostOfLifeCore/Domain/Calculation/ResolvedCalculationInput.swift) | `CalculationFieldKey`, `CalculationGap`, `ResolvedCalculationInput`, `CalculationInputDetails` |
| [AnalyticScalar.swift](../Sources/CostOfLifeCore/Domain/Analytics/AnalyticScalar.swift) | `AnalyticError`, `AnalyticScalar` |
| [BracketedRootSolver.swift](../Sources/CostOfLifeCore/Domain/Analytics/BracketedRootSolver.swift) | `BracketedRootSolver` |
| [NumericalEstimate.swift](../Sources/CostOfLifeCore/Domain/Analytics/NumericalEstimate.swift) | `NumericalInterval`, `NumericalEstimate` |
| [NumericalTolerance.swift](../Sources/CostOfLifeCore/Domain/Analytics/NumericalTolerance.swift) | `NumericalTolerance` |
| [RootEstimate.swift](../Sources/CostOfLifeCore/Domain/Analytics/RootEstimate.swift) | `RootConvergence`, `RootAssumption`, `RootFailureEvidence`, `RootEstimate` |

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
suite in its OpenSpec evidence. Existing UI, e2e and screenshot tests still cover
the shell, not future financial workflows. No physical device, signing, paid
service or external financial connection is part of this validation.
