public import Foundation
public import VeyrandiCore

public enum NativeAIReviewCadence: String, Hashable, Sendable, CaseIterable {
    case weekly, monthly
}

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

    public static func validated(
        spaceID: SpaceID, name: String, cadence: NativeAIReviewCadence
    ) -> Self? {
        do {
            return try .init(spaceID: spaceID, name: name, cadence: cadence)
        } catch {
            return nil
        }
    }

    public func updated(name: String, cadence: NativeAIReviewCadence) -> Self? {
        do {
            return try with(name: name, cadence: cadence)
        } catch {
            return nil
        }
    }

    public func paused(_ value: Bool) -> Self {
        .init(id: id, spaceID: spaceID, checkedName: name, cadence: cadence, paused: value)
    }

    private init(id: UUID, spaceID: SpaceID, checkedName: String, cadence: NativeAIReviewCadence, paused: Bool) {
        self.id = id; self.spaceID = spaceID; self.name = checkedName; self.cadence = cadence; self.paused = paused
    }

    public func currentPeriod(today: FinancialDate, firstWeekday: Int) -> NativeAIReviewPeriod? {
        do {
            return try period(today: today, firstWeekday: firstWeekday)
        } catch {
            return nil
        }
    }

    public func period(today: FinancialDate, firstWeekday: Int) throws -> NativeAIReviewPeriod {
        guard (1...7).contains(firstWeekday) else { throw DomainValidationError.invalidValue("first weekday") }
        switch cadence {
        case .monthly:
            return .init(start: try FinancialDate(year: today.year, month: today.month, day: 1))
        case .weekly:
            let epoch = try FinancialDate(year: 1970, month: 1, day: 1)
            let weekday = ((epoch.days(to: today) % 7 + 7) % 7 + 4) % 7 + 1
            return .init(start: try today.adding(days: -((weekday - firstWeekday + 7) % 7)))
        }
    }

    public func mark(_ period: NativeAIReviewPeriod) -> NativeAIReviewMark { .init(policy: id, period: period.start) }

    public func completedRun(
        for period: NativeAIReviewPeriod, in history: [NativeAnalysisRecord]
    ) -> NativeAnalysisRecord? {
        history.first {
            $0.prepared.request.review == mark(period) && $0.state == .validated
                && $0.prepared.source.spaceID == spaceID
        }
    }
}

public struct NativeAIReviewPeriod: Hashable, Sendable {
    public let start: FinancialDate
}

public struct NativeAIReviewMark: Hashable, Sendable {
    public let policy: UUID
    public let period: FinancialDate
    public init(policy: UUID, period: FinancialDate) { self.policy = policy; self.period = period }
}
