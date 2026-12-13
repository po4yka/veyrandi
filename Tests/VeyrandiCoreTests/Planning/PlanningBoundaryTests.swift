import Foundation
import Testing
import VeyrandiCore

struct PlanningBoundaryTests {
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
    }

    @Test(arguments: [
        (RecurrenceSchedule.daily(every: 0), DomainValidationError.outOfRange("schedule interval")),
        (.interval(days: 0), .outOfRange("schedule interval")),
        (.weekly(every: 0, weekdays: [1]), .outOfRange("weekdays")),
        (.weekly(every: 1, weekdays: []), .outOfRange("weekdays")),
        (.weekly(every: 1, weekdays: [0]), .outOfRange("weekdays")),
        (.weekly(every: 1, weekdays: [1, 8]), .outOfRange("weekdays")),
        (.monthly(every: 1, day: 0), .outOfRange("monthly day")),
        (.monthly(every: 1, day: 32), .outOfRange("monthly day")),
        (.monthly(every: 0, day: 15), .outOfRange("monthly day")),
        (.yearly(every: 0, month: 1, day: 1), .outOfRange("annual interval")),
        (.yearly(every: 1, month: 2, day: 30), .invalidValue("financial month day")),
        (.yearly(every: 1, month: 13, day: 1), .outOfRange("financial date")),
    ])
    func everyScheduleBranchFailsWithItsOwnError(schedule: RecurrenceSchedule, error: DomainValidationError) {
        #expect(throws: error) { try schedule.validate() }
        #expect(throws: error) {
            try RecurrenceSettings(schedule: schedule, clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        }
    }

    @Test func leapDayYearlyScheduleIsValid() throws {
        try RecurrenceSchedule.yearly(every: 1, month: 2, day: 29).validate()
        try RecurrenceSchedule.weekly(every: 1, weekdays: [1, 7]).validate()
    }

    @Test(arguments: [
        ("Mars/Olympus", nil, nil, DomainValidationError.invalidValue("timezone")),
        ("UTC", 9, nil, .outOfRange("local schedule time")),
        ("UTC", nil, 30, .outOfRange("local schedule time")),
        ("UTC", 24, 0, .outOfRange("local schedule time")),
        ("UTC", -1, 0, .outOfRange("local schedule time")),
        ("UTC", 23, 60, .outOfRange("local schedule time")),
    ])
    func scheduleClockRejectsEachInvalidPart(zone: String, hour: Int?, minute: Int?, error: DomainValidationError) {
        #expect(throws: error) { try ScheduleClock(timeZoneIdentifier: zone, hour: hour, minute: minute) }
    }

    @Test(arguments: ["EST", "PST", "IST"])
    func scheduleClockRejectsLegacyZoneAbbreviations(zone: String) {
        #expect(throws: DomainValidationError.invalidValue("timezone")) {
            try ScheduleClock(timeZoneIdentifier: zone, hour: 9, minute: 0)
        }
    }

    @Test(arguments: ["America/New_York", "Europe/Berlin", "UTC"])
    func scheduleClockAcceptsCanonicalZones(zone: String) throws {
        #expect(try ScheduleClock(timeZoneIdentifier: zone, hour: 9, minute: 0).timeZoneIdentifier == zone)
    }

    @Test func scheduleClockAcceptsTheLastValidTimeAndNoTime() throws {
        let last = try ScheduleClock(timeZoneIdentifier: "UTC", hour: 23, minute: 59)
        #expect(last.hour == 23 && last.minute == 59)
        let none = try ScheduleClock(timeZoneIdentifier: "UTC")
        #expect(none.hour == nil && none.minute == nil)
    }

    @Test func pauseMustLieInsideTheEffectiveRange() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let effective = try FinancialDateRange(
            start: FinancialDate(year: 2024, month: 1, day: 10), end: FinancialDate(year: 2024, month: 1, day: 20))
        let settings = try RecurrenceSettings(
            schedule: .daily(every: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC"))
        for (start, end) in [(9, 12), (18, 21), (5, 25)] {
            let pause = try FinancialDateRange(
                start: FinancialDate(year: 2024, month: 1, day: start),
                end: FinancialDate(year: 2024, month: 1, day: end))
            #expect(throws: DomainValidationError.outOfRange("pause outside terms")) {
                try RecurrenceTerms(metadata: metadata, effective: effective, settings: settings, pauses: [pause])
            }
        }
        let inside = try FinancialDateRange(start: effective.start, end: effective.end)
        _ = try RecurrenceTerms(metadata: metadata, effective: effective, settings: settings, pauses: [inside])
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
    }

    func exposure(
        paid: Money, returned: Money, retained: Money, disputed: Money
    ) throws -> DepositExposureAmounts {
        try DepositExposureAmounts(paid: paid, returned: returned, retained: retained, disputed: disputed)
    }

    @Test func depositExposureRejectsEachInvalidAmount() throws {
        let eur = { (value: String) in try Money(value, currency: .eur) }
        let usd = try Money("1", currency: .usd)
        let zero = try eur("0")
        let overflow = DomainValidationError.outOfRange("deposit exposure")
        let negative = DomainValidationError.outOfRange("negative amount")
        #expect(throws: negative) { try exposure(paid: eur("-1"), returned: zero, retained: zero, disputed: zero) }
        #expect(throws: negative) { try exposure(paid: eur("10"), returned: eur("-1"), retained: zero, disputed: zero) }
        #expect(throws: negative) { try exposure(paid: eur("10"), returned: zero, retained: eur("-1"), disputed: zero) }
        #expect(throws: negative) { try exposure(paid: eur("10"), returned: zero, retained: zero, disputed: eur("-1")) }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try exposure(paid: eur("100"), returned: usd, retained: zero, disputed: zero)
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try exposure(paid: eur("100"), returned: zero, retained: usd, disputed: zero)
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try exposure(paid: usd, returned: zero, retained: zero, disputed: zero)
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try exposure(paid: eur("100"), returned: zero, retained: zero, disputed: usd)
        }
        #expect(throws: overflow) {
            try exposure(paid: eur("100"), returned: eur("60"), retained: eur("41"), disputed: zero)
        }
        #expect(throws: overflow) {
            try exposure(paid: eur("100"), returned: eur("60"), retained: eur("10"), disputed: eur("30.01"))
        }
    }

    @Test func depositExposureAcceptsDisputeEqualToOutstandingAndFullSettlement() throws {
        let eur = { (value: String) in try Money(value, currency: .eur) }
        let equal = try exposure(paid: eur("100"), returned: eur("60"), retained: eur("10"), disputed: eur("30"))
        #expect(try equal.outstanding == eur("30"))
        let settled = try exposure(paid: eur("100"), returned: eur("60"), retained: eur("40"), disputed: eur("0"))
        #expect(try settled.outstanding == eur("0"))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let foreign = ScopedReference<FundingTarget>(spaceID: SpaceID(), id: EntityID())
        #expect(throws: DomainValidationError.self) { try SavingsGoal(metadata: metadata, target: foreign) }
        #expect(throws: DomainValidationError.self) {
            try PlannedSpending(
                metadata: metadata, definition: PlanDefinition(name: "Trip", kind: .event, fundingTarget: foreign))
        }
    }
}
