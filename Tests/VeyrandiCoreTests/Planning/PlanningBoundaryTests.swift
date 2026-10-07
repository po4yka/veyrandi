import Testing
import VeyrandiCore

struct PlanningBoundaryTests {
    @Test func scheduleRetainsZoneAndPolicies() throws {
        let settings = try RecurrenceSettings(
            schedule: .monthly(every: 1, day: 31), clock: ScheduleClock(timeZoneIdentifier: "Asia/Tbilisi"))
        #expect(settings.clock.timeZoneIdentifier == "Asia/Tbilisi")
        #expect(settings.missingDay == .lastValidDay)
        #expect(settings.posting == .obligationAndDraft)
        #expect(throws: DomainValidationError.self) {
            try RecurrenceSchedule.weekly(every: 0, weekdays: [1]).validate()
        }
        #expect(throws: DomainValidationError.self) {
            try RecurrenceSchedule.weekly(every: 1, weekdays: [8]).validate()
        }
        #expect(throws: DomainValidationError.self) {
            try ScheduleClock(timeZoneIdentifier: "UTC", hour: 24, minute: 0)
        }
    }

    @Test func estimateRangePreservesMissingAndRejectsInversion() throws {
        let missing = try EstimateRange()
        #expect(missing.target == nil)
        #expect(throws: DomainValidationError.self) {
            try EstimateRange(low: Money("10", currency: .eur), target: Money("9", currency: .eur))
        }
        #expect(throws: DomainValidationError.self) {
            try EstimateRange(low: Money("10", currency: .eur), high: Money("20", currency: .usd))
        }
    }

    @Test func planHierarchyRejectsCyclesAndMissingParents() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let firstID = EntityID<PlannedSpending>()
        let secondID = EntityID<PlannedSpending>()
        let first = try PlannedSpending(
            id: firstID, metadata: metadata,
            definition: PlanDefinition(
                name: "First", kind: .event, parent: ScopedReference(spaceID: metadata.spaceID, id: secondID)))
        let second = try PlannedSpending(
            id: secondID, metadata: metadata,
            definition: PlanDefinition(
                name: "Second", kind: .purchase, parent: ScopedReference(spaceID: metadata.spaceID, id: firstID)))
        #expect(throws: DomainValidationError.self) { try PlannedSpending.validateHierarchy([first, second]) }
        #expect(throws: DomainValidationError.self) { try PlannedSpending.validateHierarchy([first]) }
        let root = try PlannedSpending(
            id: secondID, metadata: metadata, definition: PlanDefinition(name: "Root", kind: .event))
        try PlannedSpending.validateHierarchy([root, first])
    }

    @Test func linkedPaymentCannotBeClaimedBeyondItsAmount() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let actual = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        let coverage = try PaidCoverage(
            metadata: metadata, obligation: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            actualComponent: actual,
            amounts: CoverageAmounts(
                obligationMoney: Money("300", currency: .eur), actualMoney: Money("300", currency: .eur)))
        #expect(throws: DomainValidationError.self) {
            try CoverageValidation.validateActualCoverage([coverage], available: [actual: Money("200", currency: .eur)])
        }
        try CoverageValidation.validateActualCoverage([coverage], available: [actual: Money("300", currency: .eur)])
    }

    @Test func depositExposureReconcilesSeparateMeanings() throws {
        let amounts = try DepositExposureAmounts(
            paid: Money("100", currency: .eur), returned: Money("60", currency: .eur),
            retained: Money("10", currency: .eur), disputed: Money("20", currency: .eur))
        #expect(try amounts.outstanding == Money("30", currency: .eur))
        #expect(throws: DomainValidationError.self) {
            try DepositExposureAmounts(
                paid: Money("100", currency: .eur), returned: Money("60", currency: .eur),
                retained: Money("41", currency: .eur), disputed: Money("0", currency: .eur))
        }
    }

    @Test func depositExposureDisputedAmountNeedsThePaidCurrencyAndFitsTheOutstandingAmount() throws {
        #expect(throws: DomainValidationError.currencyMismatch) {
            try DepositExposureAmounts(
                paid: Money("100", currency: .usd), returned: Money("0", currency: .usd),
                retained: Money("0", currency: .usd), disputed: Money("10", currency: .eur))
        }
        #expect(throws: DomainValidationError.outOfRange("deposit exposure")) {
            try DepositExposureAmounts(
                paid: Money("100", currency: .usd), returned: Money("0", currency: .usd),
                retained: Money("0", currency: .usd), disputed: Money("100.01", currency: .usd))
        }
    }

    @Test func crossSpaceFundingAndPlanLinksAreRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let foreign = ScopedReference<FundingTarget>(spaceID: SpaceID(), id: EntityID())
        #expect(throws: DomainValidationError.self) { try SavingsGoal(metadata: metadata, target: foreign) }
        #expect(throws: DomainValidationError.self) {
            try PlannedSpending(
                metadata: metadata, definition: PlanDefinition(name: "Trip", kind: .event, fundingTarget: foreign))
        }
    }
}
