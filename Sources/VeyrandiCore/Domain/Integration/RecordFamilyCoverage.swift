struct RecordFamilyCoverage {
    let reference: EntityPointer

    func includes(_ family: RecordFamily) -> Bool {
        switch family {
        case .ledger: return isLedgerTarget
        case .planning: return isPlanningTarget
        case .capital: return isCapitalTarget
        case .life: return isLifeTarget
        case .access: return isAccessTarget
        case .settings: return isSettingsTarget
        case .analysis: return isAnalysisTarget
        case .attachments: return isAttachmentsTarget
        case .sourceEvidence: return isSourceEvidenceTarget
        case .audit: return isAuditTarget
        }
    }

    var isNonRestorableTarget: Bool {
        [
            reference.isTarget(DeviceAuthorization.self),
            reference.isTarget(EncryptedEnvelope.self),
            reference.isTarget(FeedCheckpoint.self),
            reference.isTarget(KeyGrant.self),
            reference.isTarget(ProviderProfile.self),
            reference.isTarget(ReplicaCheckpoint.self),
            reference.isTarget(StatisticalObservation.self),
            reference.isTarget(SyncConflict.self),
        ].contains(true)
    }

    private var isLedgerTarget: Bool {
        [
            reference.isTarget(Account.self),
            reference.isTarget(AccountMovement.self),
            reference.isTarget(AccountOpening.self),
            reference.isTarget(AccountUnit.self),
            reference.isTarget(Category.self),
            reference.isTarget(ClassificationRule.self),
            reference.isTarget(ClassificationSplit.self),
            reference.isTarget(Counterparty.self),
            reference.isTarget(TransferCorrelation.self),
            reference.isTarget(EntryTemplate.self),
            reference.isTarget(EventComponent.self),
            reference.isTarget(ExchangeRateBasis.self),
            reference.isTarget(LedgerEvent.self),
            reference.isTarget(Place.self),
            reference.isTarget(Reconciliation.self),
            reference.isTarget(RefundLink.self),
            reference.isTarget(Tag.self),
        ].contains(true)
    }

    private var isPlanningTarget: Bool {
        [
            reference.isTarget(Budget.self),
            reference.isTarget(BudgetLimitMove.self),
            reference.isTarget(BudgetPeriod.self),
            reference.isTarget(BudgetRule.self),
            reference.isTarget(CardReserveBinding.self),
            reference.isTarget(CardReserveLink.self),
            reference.isTarget(ComponentFulfilment.self),
            reference.isTarget(CostComponent.self),
            reference.isTarget(DepositExposure.self),
            reference.isTarget(EstimateRevision.self),
            reference.isTarget(FundingAllocation.self),
            reference.isTarget(FundingTarget.self),
            reference.isTarget(FundingUse.self),
            reference.isTarget(ForecastAssumption.self),
            reference.isTarget(Milestone.self),
            reference.isTarget(Obligation.self),
            reference.isTarget(Occurrence.self),
            reference.isTarget(PaidCoverage.self),
            reference.isTarget(PaymentStage.self),
            reference.isTarget(PlanActualLink.self),
            reference.isTarget(PlanDepositSettlement.self),
            reference.isTarget(PlanVariant.self),
            reference.isTarget(PlannedSpending.self),
            reference.isTarget(RecurrenceRule.self),
            reference.isTarget(RecurrenceTerms.self),
            reference.isTarget(RepeatingPayment.self),
            reference.isTarget(SavingsGoal.self),
            reference.isTarget(Scenario.self),
            reference.isTarget(ServiceInterval.self),
            reference.isTarget(Subscription.self),
            reference.isTarget(SubscriptionActualLink.self),
            reference.isTarget(SubscriptionTerms.self),
        ].contains(true)
    }

    private var isCapitalTarget: Bool {
        [
            reference.isTarget(Asset.self),
            reference.isTarget(AssetMovement.self),
            reference.isTarget(AssetPosition.self),
            reference.isTarget(NoncashPosition.self),
            reference.isTarget(CapitalSnapshot.self),
            reference.isTarget(CardStatement.self),
            reference.isTarget(CorporateAction.self),
            reference.isTarget(CostLot.self),
            reference.isTarget(Debt.self),
            reference.isTarget(DebtSettlement.self),
            reference.isTarget(DebtTerms.self),
            reference.isTarget(DepositAgreement.self),
            reference.isTarget(DepositTerms.self),
            reference.isTarget(InstallmentAgreement.self),
            reference.isTarget(LotDisposal.self),
            reference.isTarget(PriceObservation.self),
            reference.isTarget(Trade.self),
        ].contains(true)
    }

    private var isLifeTarget: Bool {
        [
            reference.isTarget(BillParticipant.self),
            reference.isTarget(BillShare.self),
            reference.isTarget(BillSettlement.self),
            reference.isTarget(Context.self),
            reference.isTarget(ContextLink.self),
            reference.isTarget(HabitOccurrence.self),
            reference.isTarget(HabitRule.self),
            reference.isTarget(Job.self),
            reference.isTarget(ManualTaxRule.self),
            reference.isTarget(OwnedItem.self),
            reference.isTarget(PayTerms.self),
            reference.isTarget(Shift.self),
            reference.isTarget(ShoppingItem.self),
            reference.isTarget(ShoppingList.self),
            reference.isTarget(SplitBill.self),
            reference.isTarget(WarrantyTerms.self),
            reference.isTarget(WorkEstimate.self),
        ].contains(true)
    }

    private var isAccessTarget: Bool {
        [
            reference.isTarget(LocalIdentity.self),
            reference.isTarget(RecoveryDescriptor.self),
            reference.isTarget(RoleGrant.self),
            reference.isTarget(Space.self),
            reference.isTarget(SpaceInvitation.self),
            reference.isTarget(SpaceKeyEpoch.self),
            reference.isTarget(SpaceMember.self),
        ].contains(true)
    }

    private var isSettingsTarget: Bool {
        [
            reference.isTarget(ActionBinding.self),
            reference.isTarget(ActionDefinition.self),
            reference.isTarget(ActionInvocation.self),
            reference.isTarget(AppSettings.self),
            reference.isTarget(AutomationOutcome.self),
            reference.isTarget(AutomationProfile.self),
            reference.isTarget(DashboardLayout.self),
            reference.isTarget(EntitlementEvidence.self),
            reference.isTarget(PersonSettings.self),
            reference.isTarget(ReminderDefinition.self),
            reference.isTarget(ReminderDelivery.self),
            reference.isTarget(ReviewCheckpoint.self),
        ].contains(true)
    }

    private var isAnalysisTarget: Bool {
        [
            reference.isTarget(AIConversation.self),
            reference.isTarget(AIProfile.self),
            reference.isTarget(AnalysisProposal.self),
            reference.isTarget(AnalysisRun.self),
            reference.isTarget(CalculationSnapshot.self),
            reference.isTarget(ComparisonProfile.self),
            reference.isTarget(ConsentScope.self),
            reference.isTarget(ContextManifest.self),
            reference.isTarget(ModelCapability.self),
            reference.isTarget(SavedFact.self),
            reference.isTarget(UsageRecord.self),
        ].contains(true)
    }

    private var isAttachmentsTarget: Bool {
        [
            reference.isTarget(Attachment.self)
        ].contains(true)
    }

    private var isSourceEvidenceTarget: Bool {
        [
            reference.isTarget(Draft.self),
            reference.isTarget(ExternalAccountBinding.self),
            reference.isTarget(ImportBatch.self),
            reference.isTarget(ImportRow.self),
            reference.isTarget(SourceCapability.self),
            reference.isTarget(SourceEvidence.self),
        ].contains(true)
    }

    private var isAuditTarget: Bool {
        [
            reference.isTarget(ActionIntent.self),
            reference.isTarget(ActionOutcomeEvidence.self),
            reference.isTarget(AuthorizationResult.self),
            reference.isTarget(CommandReceipt.self),
            reference.isTarget(EncryptedArchiveDescriptor.self),
            reference.isTarget(ExportJob.self),
            reference.isTarget(RestoreReview.self),
            reference.isTarget(TrashGroup.self),
        ].contains(true)
    }

}
