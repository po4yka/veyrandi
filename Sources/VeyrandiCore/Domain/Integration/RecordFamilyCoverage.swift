/// Closed current-model mapping. Unknown target types have no archive coverage. Every `DomainEntity` type is in
/// exactly one family list or in the non-restorable list; `RecordFamilyCoverageTests` enforces this.
extension RecordFamily {
    internal func contains(_ reference: EntityPointer) -> Bool {
        switch self {
        case .ledger: return reference.isLedgerTarget
        case .planning: return reference.isPlanningTarget
        case .capital: return reference.isCapitalTarget
        case .life: return reference.isLifeTarget
        case .access: return reference.isAccessTarget
        case .settings: return reference.isSettingsTarget
        case .analysis: return reference.isAnalysisTarget
        case .attachments: return reference.isAttachmentsTarget
        case .sourceEvidence: return reference.isSourceEvidenceTarget
        case .audit: return reference.isAuditTarget
        }
    }
}

extension EntityPointer {
    /// Records that belong to one device, to a credential or to sync state, and observations that come from a public
    /// dataset. The restoring device rebuilds them (new authorization, new key grant, source reconnection, fresh
    /// checkpoints, a new dataset read), so no archive family covers them.
    internal var isNonRestorableTarget: Bool {
        [
            isTarget(DeviceAuthorization.self),
            isTarget(EncryptedEnvelope.self),
            isTarget(FeedCheckpoint.self),
            isTarget(KeyGrant.self),
            isTarget(ProviderProfile.self),
            isTarget(ReplicaCheckpoint.self),
            isTarget(StatisticalObservation.self),
            isTarget(SyncConflict.self),
        ].contains(true)
    }

    fileprivate var isLedgerTarget: Bool {
        [
            isTarget(Account.self),
            isTarget(AccountMovement.self),
            isTarget(AccountOpening.self),
            isTarget(AccountUnit.self),
            isTarget(Category.self),
            isTarget(ClassificationRule.self),
            isTarget(ClassificationSplit.self),
            isTarget(Counterparty.self),
            isTarget(CrossSpaceTransfer.self),
            isTarget(EntryTemplate.self),
            isTarget(EventComponent.self),
            isTarget(ExchangeRateBasis.self),
            isTarget(LedgerEvent.self),
            isTarget(Place.self),
            isTarget(Reconciliation.self),
            isTarget(RefundLink.self),
            isTarget(Tag.self),
        ].contains(true)
    }

    fileprivate var isPlanningTarget: Bool {
        [
            isTarget(Budget.self),
            isTarget(BudgetLimitMove.self),
            isTarget(BudgetPeriod.self),
            isTarget(BudgetRule.self),
            isTarget(CardReserveBinding.self),
            isTarget(CardReserveLink.self),
            isTarget(ComponentFulfilment.self),
            isTarget(CostComponent.self),
            isTarget(DepositExposure.self),
            isTarget(EstimateRevision.self),
            isTarget(FundingAllocation.self),
            isTarget(FundingTarget.self),
            isTarget(FundingUse.self),
            isTarget(ForecastAssumption.self),
            isTarget(Milestone.self),
            isTarget(Obligation.self),
            isTarget(Occurrence.self),
            isTarget(PaidCoverage.self),
            isTarget(PaymentStage.self),
            isTarget(PlanActualLink.self),
            isTarget(PlanDepositSettlement.self),
            isTarget(PlanVariant.self),
            isTarget(PlannedSpending.self),
            isTarget(RecurrenceRule.self),
            isTarget(RecurrenceTerms.self),
            isTarget(RepeatingPayment.self),
            isTarget(SavingsGoal.self),
            isTarget(Scenario.self),
            isTarget(ServiceInterval.self),
            isTarget(Subscription.self),
            isTarget(SubscriptionActualLink.self),
            isTarget(SubscriptionTerms.self),
        ].contains(true)
    }

    fileprivate var isCapitalTarget: Bool {
        [
            isTarget(Asset.self),
            isTarget(AssetMovement.self),
            isTarget(AssetPosition.self),
            isTarget(NoncashPosition.self),
            isTarget(CapitalSnapshot.self),
            isTarget(CardStatement.self),
            isTarget(CorporateAction.self),
            isTarget(CostLot.self),
            isTarget(Debt.self),
            isTarget(DebtSettlement.self),
            isTarget(DebtTerms.self),
            isTarget(DepositAgreement.self),
            isTarget(DepositTerms.self),
            isTarget(InstallmentAgreement.self),
            isTarget(LotDisposal.self),
            isTarget(PriceObservation.self),
            isTarget(Trade.self),
        ].contains(true)
    }

    fileprivate var isLifeTarget: Bool {
        [
            isTarget(BillParticipant.self),
            isTarget(BillShare.self),
            isTarget(BillSettlement.self),
            isTarget(BusinessAllocation.self),
            isTarget(Context.self),
            isTarget(ContextLink.self),
            isTarget(HabitOccurrence.self),
            isTarget(HabitRule.self),
            isTarget(Job.self),
            isTarget(ManualTaxRule.self),
            isTarget(OwnedItem.self),
            isTarget(PayTerms.self),
            isTarget(Shift.self),
            isTarget(ShoppingItem.self),
            isTarget(ShoppingList.self),
            isTarget(SplitBill.self),
            isTarget(WarrantyTerms.self),
            isTarget(WorkEstimate.self),
        ].contains(true)
    }

    fileprivate var isAccessTarget: Bool {
        [
            isTarget(LocalIdentity.self),
            isTarget(RecoveryDescriptor.self),
            isTarget(RoleGrant.self),
            isTarget(Space.self),
            isTarget(SpaceInvitation.self),
            isTarget(SpaceKeyEpoch.self),
            isTarget(SpaceMember.self),
        ].contains(true)
    }

    fileprivate var isSettingsTarget: Bool {
        [
            isTarget(ActionBinding.self),
            isTarget(ActionDefinition.self),
            isTarget(ActionInvocation.self),
            isTarget(AppSettings.self),
            isTarget(AutomationOutcome.self),
            isTarget(AutomationProfile.self),
            isTarget(DashboardLayout.self),
            isTarget(EntitlementEvidence.self),
            isTarget(PersonSettings.self),
            isTarget(ReminderDefinition.self),
            isTarget(ReminderDelivery.self),
            isTarget(ReviewCheckpoint.self),
        ].contains(true)
    }

    fileprivate var isAnalysisTarget: Bool {
        [
            isTarget(AIConversation.self),
            isTarget(AIProfile.self),
            isTarget(AnalysisProposal.self),
            isTarget(AnalysisRun.self),
            isTarget(CalculationSnapshot.self),
            isTarget(ComparisonProfile.self),
            isTarget(ConsentScope.self),
            isTarget(ContextManifest.self),
            isTarget(ModelCapability.self),
            isTarget(SavedFact.self),
            isTarget(UsageRecord.self),
        ].contains(true)
    }

    fileprivate var isAttachmentsTarget: Bool {
        [
            isTarget(Attachment.self)
        ].contains(true)
    }

    fileprivate var isSourceEvidenceTarget: Bool {
        [
            isTarget(Draft.self),
            isTarget(ExternalAccountBinding.self),
            isTarget(ImportBatch.self),
            isTarget(ImportRow.self),
            isTarget(SourceCapability.self),
            isTarget(SourceEvidence.self),
        ].contains(true)
    }

    fileprivate var isAuditTarget: Bool {
        [
            isTarget(ActionIntent.self),
            isTarget(ActionOutcomeEvidence.self),
            isTarget(AuthorizationResult.self),
            isTarget(CommandResult.self),
            isTarget(EncryptedArchiveDescriptor.self),
            isTarget(ExportJob.self),
            isTarget(RestoreReview.self),
            isTarget(TrashGroup.self),
        ].contains(true)
    }

}
