import Testing
import VeyrandiCore

struct PlanningBoundaryTests {
    /// The span of the representable days in each unit of `every`: years 1 to 9999.
    enum StrideKind: CaseIterable, CustomTestStringConvertible {
        case daily, interval, weekly, monthly, yearly

        var testDescription: String { String(describing: self) }
        var maximum: Int {
            switch self {
            case .daily, .interval: 3_652_059
            case .weekly: 521_723
            case .monthly: 119_988
            case .yearly: 9_999
            }
        }
        var error: DomainValidationError {
            switch self {
            case .daily, .interval: .outOfRange("schedule interval")
            case .weekly: .outOfRange("weekdays")
            case .monthly: .outOfRange("monthly day")
            case .yearly: .outOfRange("annual interval")
            }
        }
        func schedule(every: Int) -> RecurrenceSchedule {
            switch self {
            case .daily: .daily(every: every)
            case .interval: .interval(days: every)
            case .weekly: .weekly(every: every, weekdays: [1])
            case .monthly: .monthly(every: every, day: 31)
            case .yearly: .yearly(every: every, month: 1, day: 1)
            }
        }
    }

    @Test(arguments: StrideKind.allCases) func largestIntervalIsAcceptedAndOneMoreFails(kind: StrideKind) throws {
        try kind.schedule(every: kind.maximum).validate()
        #expect(throws: kind.error) { try kind.schedule(every: kind.maximum + 1).validate() }
        #expect(throws: kind.error) { try kind.schedule(every: Int.max).validate() }
    }

    @Test func largestMonthlyIntervalExpandsToNoSlotAfterTheAnchor() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let effective = try FinancialDateRange(
            start: FinancialDate(year: 2024, month: 1, day: 1), end: FinancialDate(year: 2026, month: 12, day: 31))
        let window = try FinancialDateRange(
            start: FinancialDate(year: 2025, month: 1, day: 1), end: FinancialDate(year: 2026, month: 12, day: 31))
        let settings = try RecurrenceSettings(
            schedule: StrideKind.monthly.schedule(every: StrideKind.monthly.maximum),
            clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        let term = try RecurrenceTerms(metadata: metadata, effective: effective, settings: settings)
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Stride", terms: [ScopedReference(spaceID: metadata.spaceID, id: term.id)])
        let slots = try ObligationCalendar.expand(
            rule: rule, terms: [AnchoredRecurrenceTerms(terms: term, anchor: effective.start)], within: window)
        #expect(slots.isEmpty)
    }

    @Test func scheduleRetainsZoneAndMissingDayPolicy() throws {
        let settings = try RecurrenceSettings(
            schedule: .monthly(every: 1, day: 31), clock: ScheduleClock(timeZoneIdentifier: "Asia/Tbilisi"))
        #expect(settings.clock.timeZoneIdentifier == "Asia/Tbilisi")
        #expect(settings.missingDay == .lastValidDay)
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
