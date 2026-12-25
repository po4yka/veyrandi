public import Foundation
public import VeyrandiCore

public struct NativeOverviewSampleSeed: Hashable, Sendable {
    public let read: FinancialEngineRead
    public let state: NativeOverviewState
}

public struct NativeOverviewSampleDataset: Sendable {
    public let scope: NativeOverviewScope
    public let deviceID: UUID
    public let referenceDate: FinancialDate
    public let referenceInstant: Date
    public let reportingCurrency: Currency = .eur

    let name: @Sendable (String) -> String

    public static let fixtureInstant = Date(timeIntervalSince1970: 1_790_251_200)

    public init(
        scope: NativeOverviewScope, deviceID: UUID, referenceInstant: Date = Self.fixtureInstant,
        name: @escaping @Sendable (String) -> String = { $0 }
    ) throws {
        self.name = name
        self.scope = scope; self.deviceID = deviceID
        self.referenceInstant = referenceInstant
        let day = Self.calendar.dateComponents([.year, .month, .day], from: referenceInstant)
        referenceDate = try .init(year: day.year ?? 0, month: day.month ?? 0, day: day.day ?? 0)
    }

    public static func latestReference(before now: Date) -> Date? {
        let limit = now.addingTimeInterval(-86_400)
        var parts = calendar.dateComponents([.year, .month], from: limit)
        parts.day = 24
        parts.hour = 12
        guard let day = calendar.date(from: parts) else { return nil }
        return day <= limit ? day : calendar.date(byAdding: .month, value: -1, to: day)
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    public func manualRates() throws -> [NativeManualRateFact] {
        [try NativeOverviewSampleLedger(dataset: self).lariRate()]
    }

    public func seed(
        repository: any LedgerRepository, overviewStore: any NativeOverviewStore
    ) async throws -> NativeOverviewSampleSeed {
        var read = try await repository.read(spaceID: scope.spaceID)
        try scope.require(read)
        let data = try NativeOverviewSampleLedger(dataset: self)
        let initial = try data.command(operations: data.baseOperations(), phase: 0)
        if read.ledger.receipt(for: initial.identity.operationID)?.command.identity != initial.identity {
            guard read.ledger == (try LedgerBook(spaceID: scope.spaceID)) else {
                throw DomainValidationError.conflict
            }
            read = try await repository.commit(initial, expectedBasis: read.basis, at: referenceInstant).read
        }
        if !data.hasPhase(1, in: read) {
            let goal = try data.goalSource()
            let input = try NativeGoalAssignmentInput(
                restoringAllocationID: .init(data.id(81)), operationID: data.phaseID(1), goal: goal,
                cutoff: referenceDate, timeZoneIdentifier: "UTC",
                source: .accountUnit(.init(spaceID: scope.spaceID, id: data.savingsUnit.id)))
            let prepared = try NativeGoalAssignmentPreparation.prepare(
                input, amount: Money("3000", currency: .eur), read: read,
                deviceID: deviceID, at: referenceInstant)
            read = try await repository.commit(
                prepared.command, expectedBasis: prepared.expectedBasis, at: referenceInstant
            ).read
        }
        for index in 0..<3 where !data.hasPhase(index + 2, in: read) {
            let plan = try data.subscription(index)
            let review = NativeSubscriptionReview(
                proposed: plan, original: nil, operationID: data.phaseID(index + 2),
                cutoff: referenceDate, timeZoneIdentifier: "UTC")
            let prepared = try NativeSubscriptionPreparation.prepare(
                review, read: read, deviceID: deviceID, at: referenceInstant)
            read = try await repository.commit(
                prepared.command, expectedBasis: prepared.expectedBasis, at: referenceInstant
            ).read
        }
        read = try await seedExtras(read, data: data, repository: repository)
        var state = try await overviewStore.read(scope: scope)
        if state.revision == .initial {
            let proposed = try data.content()
            for trip in proposed.trips { try trip.requireValidLinks(in: read, scope: scope) }
            state = try await overviewStore.save(proposed, expectedRevision: .initial)
        }
        return .init(read: read, state: state)
    }
}
