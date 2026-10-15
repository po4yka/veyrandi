import Foundation
public import VeyrandiCore

public struct NativeOverviewScope: Hashable, Sendable {
    public let ownerID: EntityID<LocalIdentity>
    public let spaceID: SpaceID
    public init(ownerID: EntityID<LocalIdentity>, spaceID: SpaceID) {
        self.ownerID = ownerID; self.spaceID = spaceID
    }
    public func require(_ read: FinancialEngineRead) throws {
        guard read.basis.principal == ownerID, read.basis.spaceID == spaceID else {
            throw DomainValidationError.scopeMismatch
        }
    }
}

public enum NativeOverviewCashFlowMode: String, CaseIterable, Hashable, Sendable {
    case overTime, flow
}

/// Personal noncash inputs and layout. Saving this value never posts a ledger event.
public struct NativeOverviewState: Hashable, Sendable {
    public let scope: NativeOverviewScope
    public let revision: Revision
    public let blocks: [DashboardBlock]
    public let cashFlowMode: NativeOverviewCashFlowMode
    public let trips: [NativeOverviewTrip]
    public let workInsight: NativeOverviewWorkInsight?

    public init(
        scope: NativeOverviewScope, revision: Revision = .initial, blocks: [DashboardBlock]? = nil,
        cashFlowMode: NativeOverviewCashFlowMode = .overTime, trips: [NativeOverviewTrip] = [],
        workInsight: NativeOverviewWorkInsight? = nil
    ) throws {
        let arrangement = blocks ?? Self.defaultBlocks
        guard Set(arrangement.map(\.kind)).count == arrangement.count,
            Set(trips.map(\.id)).count == trips.count
        else { throw DomainValidationError.duplicateIdentity }
        guard trips.count <= 256 else { throw DomainValidationError.outOfRange("overview contexts") }
        self.scope = scope; self.revision = revision; self.blocks = arrangement
        self.cashFlowMode = cashFlowMode; self.trips = trips; self.workInsight = workInsight
    }

    public static var defaultBlocks: [DashboardBlock] {
        let kinds: [DashboardBlockKind] = [
            .cashFlow, .week, .topSpending, .netWorth, .liabilities, .assets, .goals, .accounts,
            .upcomingPayments, .categories, .context, .insights,
        ]
        return kinds.map { .init(kind: $0) }
    }

    public static func fresh(for read: FinancialEngineRead) throws -> Self {
        try .init(scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
    }

    public func replacing(
        blocks: [DashboardBlock]? = nil, cashFlowMode: NativeOverviewCashFlowMode? = nil,
        trips: [NativeOverviewTrip]? = nil, revision: Revision? = nil
    ) throws -> Self {
        try .init(
            scope: scope, revision: revision ?? self.revision, blocks: blocks ?? self.blocks,
            cashFlowMode: cashFlowMode ?? self.cashFlowMode, trips: trips ?? self.trips, workInsight: workInsight)
    }

    public func replacing(workInsight: NativeOverviewWorkInsight?) throws -> Self {
        try .init(
            scope: scope, revision: revision, blocks: blocks, cashFlowMode: cashFlowMode,
            trips: trips, workInsight: workInsight)
    }
}

public protocol NativeOverviewStore: Sendable {
    func read(scope: NativeOverviewScope) async throws -> NativeOverviewState
    func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState
}
