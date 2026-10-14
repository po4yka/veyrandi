public import Foundation

/// Immutable local owner intent. Forecast clock and original facts are independent of later display settings.
public struct ReviewedSubscriptionOwner: Hashable, Sendable {
    public let plan: SubscriptionPlan
    public let original: SubscriptionPlan?
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let preparedAt: Date
    public init(
        plan: SubscriptionPlan, original: SubscriptionPlan?, basis: CalculationReadBasis,
        cutoff: FinancialDate, timeZoneIdentifier: String, preparedAt: Date
    ) throws {
        try plan.subscription.metadata.require(spaceID: basis.spaceID)
        try original?.subscription.metadata.require(spaceID: basis.spaceID)
        _ = try ScheduleClock(timeZoneIdentifier: timeZoneIdentifier)
        self.plan = plan; self.original = original; self.basis = basis; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier; self.preparedAt = preparedAt
    }
    public func requireCurrent(in book: LedgerBook, at instant: Date) throws {
        guard book.spaceID == basis.spaceID, book.generation == basis.storeGeneration,
            book.planning.subscriptions.first(where: { $0.subscription.id == plan.subscription.id }) == original,
            try financialDay(preparedAt) == cutoff, try financialDay(instant) == cutoff
        else { throw DomainValidationError.conflict }
    }
    private func financialDay(_ instant: Date) throws -> FinancialDate {
        guard instant.timeIntervalSinceReferenceDate.isFinite,
            let zone = DomainTimeZone.zone(for: timeZoneIdentifier)
        else {
            throw DomainValidationError.invalidValue("subscription review clock")
        }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else {
            throw DomainValidationError.invalidValue("subscription review day")
        }
        return try .init(year: year, month: month, day: day)
    }

}

extension LedgerBook {
    func requireSubscriptionReview(_ command: LedgerCommand, at instant: Date) throws {
        let reviews = command.operations.compactMap { operation -> ReviewedSubscriptionOwner? in
            if case .reviewedSubscription(let value) = operation { value } else { nil }
        }
        guard !reviews.isEmpty else { return }
        guard reviews.count == 1, command.operations.count == 1 else { throw DomainValidationError.conflict }
        try reviews[0].requireCurrent(in: self, at: instant)
    }
}
