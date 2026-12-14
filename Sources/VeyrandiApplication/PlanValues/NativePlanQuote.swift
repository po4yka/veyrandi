public import Foundation
public import VeyrandiCore

public enum NativePlanConfidence: String, Hashable, Sendable, CaseIterable { case low, medium, high }
public enum NativePlanPriority: String, Hashable, Sendable, CaseIterable { case low, normal, high }

public struct NativePlanQuote: Hashable, Sendable {
    public var source: String?
    public var observed: FinancialDate?
    public var validUntil: FinancialDate?
    public var low: Money?
    public var high: Money?
    public var confidence: NativePlanConfidence?

    public init(
        source: String? = nil, observed: FinancialDate? = nil, validUntil: FinancialDate? = nil, low: Money? = nil,
        high: Money? = nil, confidence: NativePlanConfidence? = nil
    ) {
        self.source = source
        self.observed = observed
        self.validUntil = validUntil
        self.low = low
        self.high = high
        self.confidence = confidence
    }

    public func expired(on day: FinancialDate) -> Bool { validUntil.map { $0 < day } ?? false }
}

public struct NativePlanEstimateRevision: Hashable, Sendable {
    public let previous: Money?
    public let revised: Money?
    public let reason: String?
    public let changedAt: Date

    public init(previous: Money?, revised: Money?, reason: String?, at changedAt: Date) {
        self.previous = previous
        self.revised = revised
        self.reason = reason
        self.changedAt = changedAt
    }

    public var change: Money? {
        guard let previous, let revised, previous.currency == revised.currency else { return nil }
        do {
            return try revised.subtracting(previous)
        } catch {
            NativeFailureLog.record("plan estimate change", error)
            return nil
        }
    }
}
