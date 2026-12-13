public import Foundation
public import VeyrandiCore

public struct NativeCapitalSnapshotPrepared: Hashable, Sendable {
    public let snapshots: [CapitalSnapshot]
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

// swiftlint:disable function_parameter_count
public enum NativeCapitalSnapshotPreparation {
    public static func save(
        capital: NativeOverviewCapital, today: FinancialDate, currency: Currency, read: FinancialEngineRead,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> NativeCapitalSnapshotPrepared {
        let snapshot = try CapitalSnapshot(
            metadata: .init(spaceID: read.basis.spaceID, createdAt: instant), date: today, origin: .saved,
            currency: currency, assets: capital.assetTotal, liabilities: capital.liabilityTotal,
            netWorth: capital.netWorth, estimates: capital.estimates)
        return try prepared([snapshot], read: read, deviceID: deviceID, operationID: operationID, at: instant)
    }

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
                    netWorth: totals.netWorth.map(NativeOverviewCapitalRead.money), estimates: totals.estimates))
        }
        guard !snapshots.isEmpty else { return nil }
        return try prepared(snapshots, read: read, deviceID: deviceID, operationID: UUID(), at: instant)
    }

    public static func isStale(_ snapshot: CapitalSnapshot, current: Money?) -> Bool {
        guard let retained = snapshot.netWorth, let current else { return false }
        return retained != current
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
        let digest = try CommandFingerprint.digest(values)
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest),
            operations: snapshots.map { .capitalSnapshot($0) }, authorDeviceID: deviceID)
        _ = try read.ledger.applying(command, at: instant)
        return .init(snapshots: snapshots, command: command, expectedBasis: read.basis)
    }
}
// swiftlint:enable function_parameter_count
