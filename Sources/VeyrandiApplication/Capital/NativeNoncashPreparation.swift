import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeNoncashInput: Hashable, Sendable {
    public let source: NoncashPosition?
    public let spaceID: SpaceID
    public let operationID: UUID
    public let positionID: EntityID<NoncashPosition>
    public let valuationID: UUID
    public let cutoff: FinancialDate
    public var name: String
    public var direction: NoncashDirection
    public var ownership: ExactDecimal
    public var freshnessDays: Int
    public var included: Bool
    public var economicIdentity: String?
    public var note: String
    public var date: FinancialDate
    public var valuationSource: String
    /// The current valuation that a correction replaces. Its date stays, and the original stays in history.
    public var corrects: NoncashValuation? {
        didSet {
            guard let corrects else { return }
            date = corrects.date; valuationSource = corrects.source
        }
    }
    public init(spaceID: SpaceID, cutoff: FinancialDate, direction: NoncashDirection, source: NoncashPosition? = nil) {
        self.source = source; self.spaceID = spaceID; self.cutoff = cutoff
        operationID = UUID(); positionID = source?.id ?? .init(); valuationID = UUID(); date = cutoff
        name = source?.definition.name ?? ""; self.direction = source?.definition.direction ?? direction
        ownership = source?.definition.ownership ?? .one; freshnessDays = source?.definition.freshnessDays ?? 365
        included = source?.definition.includedInNetWorth ?? true
        economicIdentity = source?.definition.economicIdentity; note = source?.definition.note ?? ""
        valuationSource = ""
    }
}

public struct NativeNoncashPrepared: Hashable, Sendable {
    public let original: NoncashPosition?
    /// The valuation that a correction replaces.
    public let corrected: NoncashValuation?
    public let owner: NoncashPosition
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let preparedAt: Date
}

/// Prepares one change of a noncash position. A new value adds a valuation, and the earlier ones stay as entered.
public enum NativeNoncashPreparation {
    public static func prepare(
        _ input: NativeNoncashInput, value: Money?, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeNoncashPrepared {
        guard input.spaceID == read.basis.spaceID else { throw DomainValidationError.scopeMismatch }
        if let source = input.source {
            guard read.ledger.capital.noncash.contains(source), source.metadata.state.isActive else {
                throw DomainValidationError.conflict
            }
        }
        var valuations = input.source?.valuations ?? []
        if let corrects = input.corrects {
            try requireCorrection(corrects, of: input, value: value, at: instant)
        }
        if let value {
            guard input.date <= input.cutoff else { throw DomainValidationError.outOfRange("future valuation") }
            valuations.append(
                try .init(
                    id: input.valuationID, date: input.date, value: value, source: input.valuationSource,
                    recordedAt: instant))
        }
        let note = input.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let owner = try NoncashPosition(
            id: input.positionID,
            metadata: input.source?.metadata ?? .init(spaceID: read.basis.spaceID, createdAt: instant),
            definition: .init(
                name: input.name, direction: input.direction, ownership: input.ownership,
                freshnessDays: input.freshnessDays, includedInNetWorth: input.included,
                economicIdentity: input.economicIdentity, note: note.isEmpty ? nil : note),
            valuations: valuations)
        let expected = input.source.map {
            ExpectedLedgerRevision(
                target: .noncashPosition(.init(spaceID: read.basis.spaceID, id: $0.id)), revision: $0.metadata.revision)
        }
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, owner: owner, read: read, deviceID: deviceID, at: instant),
                expectedRevisions: expected.map { [$0] } ?? []),
            operations: [.noncashPosition(owner)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(
            original: input.source, corrected: input.corrects, owner: owner, command: command,
            expectedBasis: read.basis, preparedAt: instant)
    }

    /// A correction names the current record of its date, keeps that date, and states another value later.
    private static func requireCorrection(
        _ corrects: NoncashValuation, of input: NativeNoncashInput, value: Money?, at instant: Date
    ) throws {
        guard let source = input.source, source.valuations.contains(corrects), !source.replaced(corrects) else {
            throw DomainValidationError.conflict
        }
        guard let value, value != corrects.value, input.date == corrects.date, instant > corrects.recordedAt else {
            throw DomainValidationError.invalidValue("noncash valuation correction")
        }
    }

    private static func digest(
        _ input: NativeNoncashInput, owner: NoncashPosition, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> String {
        let basis = read.basis
        let values = [
            input.operationID.uuidString, owner.id.rawValue.uuidString, String(owner.metadata.revision.rawValue),
            String(describing: owner.definition), String(describing: owner.valuations),
            String(describing: input.cutoff), input.corrects?.id.uuidString ?? "", basis.spaceID.rawValue.uuidString,
            basis.storeID.uuidString,
            basis.principal.rawValue.uuidString, String(basis.storeGeneration.rawValue),
            String(basis.accessRevision.generation.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
