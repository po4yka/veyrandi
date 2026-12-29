public import Foundation
public import VeyrandiCore

public struct NativeSubscriptionPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let plan: SubscriptionPlan
    public let review: ReviewedSubscriptionOwner
    public let originalCalculation: FinancialCalculationResult<SubscriptionCostCalculation>?
    public let calculation: FinancialCalculationResult<SubscriptionCostCalculation>
}

public struct NativeSubscriptionReview: Hashable, Sendable {
    public let proposed: SubscriptionPlan
    public let original: SubscriptionPlan?
    public let operationID: UUID
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public init(
        proposed: SubscriptionPlan, original: SubscriptionPlan?, operationID: UUID, cutoff: FinancialDate,
        timeZoneIdentifier: String
    ) {
        self.proposed = proposed; self.original = original; self.operationID = operationID; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier
    }
}

public enum NativeSubscriptionPreparation {
    public static func prepare(
        _ review: NativeSubscriptionReview, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeSubscriptionPrepared {
        let proposed = review.proposed; let original = review.original
        guard proposed.subscription.metadata.spaceID == read.ledger.spaceID else {
            throw DomainValidationError.scopeMismatch
        }
        let current = read.ledger.planning.subscriptions.first { $0.subscription.id == proposed.subscription.id }
        guard current == original else { throw DomainValidationError.conflict }
        if let reference = proposed.subscription.profile.category {
            guard let category = read.ledger.catalog.categories.first(where: { $0.id == reference.id }),
                category.metadata.state.isActive, category.applicability != .income
            else { throw DomainValidationError.invalidValue("subscription category") }
        }
        let target = LedgerEntityReference.subscription(
            .init(spaceID: read.ledger.spaceID, id: proposed.subscription.id))
        let expected =
            original.map { [ExpectedLedgerRevision(target: target, revision: $0.subscription.metadata.revision)] } ?? []
        let intent = try ReviewedSubscriptionOwner(
            plan: proposed, original: original, basis: read.basis,
            cutoff: review.cutoff, timeZoneIdentifier: review.timeZoneIdentifier, preparedAt: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: review.operationID,
                payloadDigest: digest(intent, deviceID: deviceID), expectedRevisions: expected),
            operations: [.reviewedSubscription(intent)], authorDeviceID: deviceID, detailedHistory: true)
        let projected = try read.ledger.applying(command, at: instant).book
        guard
            let plan = projected.planning.subscriptions.first(where: { $0.subscription.id == proposed.subscription.id })
        else {
            throw DomainValidationError.missingReference("prepared subscription")
        }
        let calculation = try evaluate(plan, read: read, cutoff: review.cutoff)
        return .init(
            command: command, expectedBasis: read.basis, plan: plan, review: intent,
            originalCalculation: try original.map { try evaluate($0, read: read, cutoff: review.cutoff) },
            calculation: calculation)
    }

    public static func evaluate(
        _ plan: SubscriptionPlan, read: FinancialEngineRead, cutoff: FinancialDate,
        period: FinancialDateRange? = nil, rates: [ExchangeRateBasis] = []
    ) throws -> FinancialCalculationResult<SubscriptionCostCalculation> {
        var records = SubscriptionCostRecords()
        records.recurrenceTerms = plan.recurrences; records.terms = plan.terms; records.access = plan.access
        records.actualLinks = read.ledger.effectiveActualLinks(for: plan)
        records.subscriptions =
            read.ledger.planning.subscriptions.filter { $0.subscription.id != plan.subscription.id }.map(\.subscription)
            + [plan.subscription]
        return try SubscriptionCostEngine.evaluate(
            .init(
                subscription: plan.subscription, rule: plan.rule,
                period: period ?? plan.horizon, ledger: read.ledger, records: records),
            context: .init(
                basis: read.basis, cutoff: cutoff, reportingCurrency: plan.reportingCurrency, rates: rates),
            current: read.basis)
    }

    static func digest(_ review: ReviewedSubscriptionOwner, deviceID: UUID) throws -> String {
        let plan = review.plan
        var values = [
            plan.subscription.id.rawValue.uuidString, plan.subscription.name,
            plan.subscription.metadata.spaceID.rawValue.uuidString,
            String(plan.subscription.metadata.revision.rawValue),
            state(plan.subscription.metadata.state), plan.rule.id.rawValue.uuidString, plan.rule.name,
            state(plan.rule.metadata.state), plan.reportingCurrency.code, range(plan.horizon),
            plan.subscription.counterparty?.id.rawValue.uuidString ?? "", deviceID.uuidString,
        ]
        values += profile(plan.subscription.profile)
        values += [
            review.basis.storeID.uuidString, review.basis.principal.rawValue.uuidString,
            String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue),
            day(review.cutoff), review.timeZoneIdentifier, String(review.preparedAt.timeIntervalSinceReferenceDate),
        ]
        for item in plan.recurrences {
            values +=
                [
                    item.terms.id.rawValue.uuidString, state(item.terms.metadata.state), range(item.terms.effective),
                    day(item.anchor), schedule(item.terms.settings.schedule),
                    item.terms.settings.clock.timeZoneIdentifier,
                    String(item.terms.settings.clock.hour ?? -1), String(item.terms.settings.clock.minute ?? -1),
                ]
            values.append(item.terms.settings.missingDay.rawValue)
            values.append(contentsOf: item.terms.pauses.map(range))
        }
        for item in plan.terms {
            values += [
                item.id.rawValue.uuidString, state(item.metadata.state), range(item.effective), item.currency.code,
                amount(item.charge.low), amount(item.charge.target),
            ]
            values.append(amount(item.charge.high))
        }
        for item in plan.access {
            values += [item.id.rawValue.uuidString, state(item.metadata.state), range(item.dates), item.kind.rawValue]
        }
        for link in plan.actualLinks {
            values += [
                link.id.rawValue.uuidString, link.actual.id.rawValue.uuidString,
                state(link.metadata.state), amount(link.share),
            ]
        }
        return try CommandFingerprint.digest(values)
    }
    private static func amount(_ money: Money?) -> String {
        money.map { $0.currency.code + ":" + $0.amount.canonicalString } ?? "?"
    }
    private static func day(_ value: FinancialDate) -> String { "\(value.year)-\(value.month)-\(value.day)" }
    private static func range(_ value: FinancialDateRange) -> String { day(value.start) + ":" + day(value.end) }
    private static func state(_ value: LifecycleState) -> String {
        switch value {
        case .active: "active"
        case .archived: "archived"
        case .trashed(let date): "trashed:\(date.timeIntervalSinceReferenceDate)"
        }
    }
    private static func schedule(_ value: RecurrenceSchedule) -> String {
        switch value {
        case .daily(let count): "daily:\(count)"
        case .weekly(let count, let weekdays):
            "weekly:\(count):" + weekdays.sorted().map(String.init).joined(separator: ",")
        case .monthly(let count, let day): "monthly:\(count):\(day)"
        case .yearly(let count, let month, let day): "yearly:\(count):\(month):\(day)"
        case .interval(let days): "interval:\(days)"
        }
    }

    private static func profile(_ value: SubscriptionProfile) -> [String] {
        let reminder =
            switch value.reminder {
            case .standard: "standard"
            case .off: "off"
            case .daysBefore(let days): String(days)
            }
        return [
            value.kind.rawValue, value.service ?? "", value.paymentAccount?.id.rawValue.uuidString ?? "",
            value.category?.id.rawValue.uuidString ?? "",
            value.website?.absoluteString ?? "",
            value.usage.map { "\($0.inUse) \(day($0.day))" } ?? "", reminder,
        ]
    }
}

extension NativeSubscriptionPreparation {
    public static func calculationIfAvailable(
        _ plan: SubscriptionPlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> FinancialCalculationResult<SubscriptionCostCalculation>? {
        do { return try evaluate(plan, read: read, cutoff: cutoff) } catch { return nil }
    }
}
