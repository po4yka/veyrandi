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

    /// The automatic snapshots that are due: every completed month end after the last automatic one, or only the
    /// last completed month end when there is none yet. Nil when none is due.
    public static func monthEnds(
        capital: NativeOverviewCapital, today: FinancialDate, currency: Currency, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> NativeCapitalSnapshotPrepared? {
        let latest = read.ledger.capital.snapshots.filter { $0.origin == .monthEnd }.map(\.date).max()
        let completed = capital.monthly.filter { $0.date < today && isMonthEnd($0.date) }
        let due = latest.map { last in completed.filter { $0.date > last } } ?? completed.suffix(1)
        guard !due.isEmpty else { return nil }
        let snapshots = try due.map {
            try CapitalSnapshot(
                metadata: .init(spaceID: read.basis.spaceID, createdAt: instant), date: $0.date, origin: .monthEnd,
                currency: currency, assets: $0.assets, liabilities: $0.liabilities, netWorth: $0.netWorth)
        }
        return try prepared(snapshots, read: read, deviceID: deviceID, operationID: UUID(), at: instant)
    }

    /// True when the current figure of the snapshot's day differs from the saved one.
    public static func isStale(_ snapshot: CapitalSnapshot, current: Money?) -> Bool {
        snapshot.netWorth != current
    }

    private static func isMonthEnd(_ day: FinancialDate) -> Bool {
        (try? day.adding(days: 1).month) != day.month
    }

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
