public import Foundation
public import VeyrandiCore

public enum NativeAIReviewCadence: String, Hashable, Sendable, CaseIterable {
    case weekly, monthly
}

/// A saved periodic review of one space. It holds no consent and runs nothing by itself: each Generate sends
/// through the normal request, which a cloud route reviews first.
public struct NativeAIReviewPolicy: Hashable, Sendable, Identifiable {
    public static let longestName = 80
    public let id: UUID
    public let spaceID: SpaceID
    public let name: String
    public let cadence: NativeAIReviewCadence
    public let paused: Bool

    public init(
        id: UUID = UUID(), spaceID: SpaceID, name: String, cadence: NativeAIReviewCadence, paused: Bool = false
    ) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= Self.longestName else {
            throw DomainValidationError.invalidValue("review name")
        }
        self.id = id; self.spaceID = spaceID; self.name = trimmed; self.cadence = cadence; self.paused = paused
    }

    public func with(name: String? = nil, cadence: NativeAIReviewCadence? = nil, paused: Bool? = nil) throws -> Self {
        try .init(
            id: id, spaceID: spaceID, name: name ?? self.name, cadence: cadence ?? self.cadence,
            paused: paused ?? self.paused)
    }

    /// The period that holds `today`: its calendar month, or its week from `firstWeekday` (1 is Sunday, as in
    /// `Calendar`). Missed periods do not queue: only the current period can be generated.
    public func period(today: FinancialDate, firstWeekday: Int) throws -> NativeAIReviewPeriod {
        guard (1...7).contains(firstWeekday) else { throw DomainValidationError.invalidValue("first weekday") }
        switch cadence {
        case .monthly:
            return .init(start: try FinancialDate(year: today.year, month: today.month, day: 1))
        case .weekly:
            // 1 January 1970 was a Thursday, weekday 5.
            let epoch = try FinancialDate(year: 1970, month: 1, day: 1)
            let weekday = ((epoch.days(to: today) % 7 + 7) % 7 + 4) % 7 + 1
            return .init(start: try today.adding(days: -((weekday - firstWeekday + 7) % 7)))
        }
    }

    /// The mark that a run of this review and period carries.
    public func mark(_ period: NativeAIReviewPeriod) -> NativeAIReviewMark { .init(policy: id, period: period.start) }

    /// The validated run of this period. A second Generate opens it and sends nothing.
    public func completedRun(
        for period: NativeAIReviewPeriod, in history: [NativeAnalysisRecord]
    ) -> NativeAnalysisRecord? {
        history.first {
            $0.prepared.request.review == mark(period) && $0.state == .validated
                && $0.prepared.source.spaceID == spaceID
        }
    }
}

/// The first day of a review period. The same review and day always give the same period.
public struct NativeAIReviewPeriod: Hashable, Sendable {
    public let start: FinancialDate
}

/// The review and period that generated a run.
public struct NativeAIReviewMark: Hashable, Sendable {
    public let policy: UUID
    public let period: FinancialDate
    public init(policy: UUID, period: FinancialDate) { self.policy = policy; self.period = period }
}
