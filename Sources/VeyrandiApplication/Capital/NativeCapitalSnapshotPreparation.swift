import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeCapitalSnapshotPrepared: Hashable, Sendable {
    public let snapshots: [CapitalSnapshot]
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

// The intent, its read, and its retry identity stay explicit at this boundary.
// swiftlint:disable function_parameter_count
/// Prepares retained Capital snapshots: one the person saves, and the automatic snapshot of each completed month
/// end. A snapshot keeps the figures of the Capital projection as they were; it moves no cash.
public enum NativeCapitalSnapshotPreparation {
    /// The snapshot of today, saved by the person.
    public static func save(
        capital: NativeOverviewCapital, today: FinancialDate, currency: Currency, read: FinancialEngineRead,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> NativeCapitalSnapshotPrepared {
        let snapshot = try CapitalSnapshot(
            metadata: .init(spaceID: read.basis.spaceID, createdAt: instant), date: today, origin: .saved,
            currency: currency, assets: capital.assetTotal, liabilities: capital.liabilityTotal,
            netWorth: capital.netWorth)
        return try prepared([snapshot], read: read, deviceID: deviceID, operationID: operationID, at: instant)
    }

    /// Start with the last completed month. Later runs fill missing months after that first snapshot.
    public static func monthEnds(
        query: NativeOverviewQuery, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeCapitalSnapshotPrepared? {
        let retained = Set(read.ledger.capital.snapshots.filter { $0.origin == .monthEnd }.map(\.date))
        let last = monthIndex(query.today) - 1
        let first = retained.min().map { monthIndex($0) + 1 } ?? last
        guard first <= last, first >= 12 else { return nil }

        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: instant)
        var snapshots: [CapitalSnapshot] = []
        for month in first...last {
            try Task.checkCancellation()
            let next = month + 1
            let date = try FinancialDate(year: next / 12, month: next % 12 + 1, day: 1).adding(days: -1)
            guard !retained.contains(date) else { continue }
            let totals = try NativeOverviewCapitalSources.capture(read: read, query: query, cutoff: date)
            snapshots.append(
                try CapitalSnapshot(
                    metadata: metadata, date: date, origin: .monthEnd, currency: query.reportingCurrency,
                    assets: totals.assets.map(NativeOverviewCapitalRead.money),
                    liabilities: totals.liabilities.map(NativeOverviewCapitalRead.money),
                    netWorth: totals.netWorth.map(NativeOverviewCapitalRead.money)))
        }
        guard !snapshots.isEmpty else { return nil }
        return try prepared(snapshots, read: read, deviceID: deviceID, operationID: UUID(), at: instant)
    }

    /// True when the current figure of the snapshot's day differs from the saved one.
    public static func isStale(_ snapshot: CapitalSnapshot, current: Money?) -> Bool {
        snapshot.netWorth != current
    }

    private static func monthIndex(_ date: FinancialDate) -> Int { date.year * 12 + date.month - 1 }

    private static func prepared(
        _ snapshots: [CapitalSnapshot], read: FinancialEngineRead, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) throws -> NativeCapitalSnapshotPrepared {
        let values =
            [operationID.uuidString, read.basis.spaceID.rawValue.uuidString, read.basis.storeID.uuidString]
            + snapshots.map { "\($0.id.rawValue.uuidString) \($0.date) \($0.origin.rawValue)" }
            + [deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate)]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest),
            operations: snapshots.map { .capitalSnapshot($0) }, authorDeviceID: deviceID)
        _ = try read.ledger.applying(command, at: instant)
        return .init(snapshots: snapshots, command: command, expectedBasis: read.basis)
    }
}
// swiftlint:enable function_parameter_count
