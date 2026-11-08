import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeNoncashArchivePrepared: Hashable, Sendable {
    public let owner: NoncashPosition
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Prepares the archive of a noncash position. Net worth stops counting it from the date; its valuations stay.
public enum NativeNoncashArchivePreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        position: EntityID<NoncashPosition>, on date: FinancialDate, cutoff: FinancialDate, read: FinancialEngineRead,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> NativeNoncashArchivePrepared {
        guard let old = read.ledger.capital.noncash.first(where: { $0.id == position }), old.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        guard date <= cutoff else { throw DomainValidationError.outOfRange("future archive") }
        let metadata = try RecordMetadata(
            spaceID: old.metadata.spaceID, revision: old.metadata.revision, createdAt: old.metadata.createdAt,
            updatedAt: max(instant, old.metadata.updatedAt), state: .archived)
        let owner = try NoncashPosition(
            id: old.id, metadata: metadata, definition: old.definition, valuations: old.valuations, archivedOn: date)
        let space = read.basis.spaceID
        let values = [
            operationID.uuidString, old.id.rawValue.uuidString, String(old.metadata.revision.rawValue),
            String(describing: date), space.rawValue.uuidString, read.basis.storeID.uuidString,
            String(read.basis.storeGeneration.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID, payloadDigest: digest,
                expectedRevisions: [
                    .init(
                        target: .noncashPosition(.init(spaceID: space, id: old.id)), revision: old.metadata.revision)
                ]),
            operations: [.noncashPosition(owner)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(owner: owner, command: command, expectedBasis: read.basis)
    }
}
