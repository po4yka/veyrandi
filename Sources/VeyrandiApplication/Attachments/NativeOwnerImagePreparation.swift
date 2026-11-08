import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeOwnerImagePrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
}

/// Prepares the image of a holding or a goal, or its removal. The file stays in the attachment store; the owner
/// names it. Records, values and cash stay as entered.
public enum NativeOwnerImagePreparation {
    // The reviewed intent, its read, and its retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    public static func prepare(
        owner: NativeAttachmentOwner, image: EntityID<Attachment>?, read: FinancialEngineRead, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> NativeOwnerImagePrepared {
        let space = read.basis.spaceID
        let reference = image.map { ScopedReference<Attachment>(spaceID: space, id: $0) }
        let operation: LedgerCommandOperation
        let expected: ExpectedLedgerRevision
        switch owner {
        case .holding(let id):
            guard let source = read.ledger.capital.holdings.first(where: { $0.position.id == id }),
                source.position.metadata.state.isActive
            else { throw DomainValidationError.conflict }
            let old = source.position
            guard old.image != reference else { throw DomainValidationError.invalidValue("image unchanged") }
            let position = try AssetPosition(
                id: old.id, metadata: old.metadata, asset: old.asset, account: old.account, basis: old.basis,
                includedInNetWorth: old.includedInNetWorth, image: reference)
            operation = .investmentHolding(
                try InvestmentHoldingPlan(
                    position: position, costCurrency: source.costCurrency, records: source.records))
            expected = .init(target: .assetPosition(.init(spaceID: space, id: id)), revision: old.metadata.revision)
        case .goal(let id):
            guard let old = read.ledger.planning.goals.first(where: { $0.id == id }), old.metadata.state.isActive
            else { throw DomainValidationError.conflict }
            guard old.image != reference else { throw DomainValidationError.invalidValue("image unchanged") }
            operation = .goal(
                try SavingsGoal(
                    id: old.id, metadata: old.metadata, target: old.target, account: old.account, image: reference))
            expected = .init(target: .goal(.init(spaceID: space, id: id)), revision: old.metadata.revision)
        case .event:
            throw DomainValidationError.invalidValue("image owner")
        }
        let values = [
            operationID.uuidString, owner.kind, owner.rawID.uuidString, String(expected.revision.rawValue),
            image?.rawValue.uuidString ?? "", space.rawValue.uuidString, read.basis.storeID.uuidString,
            String(read.basis.storeGeneration.rawValue), deviceID.uuidString,
            String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: [expected]),
            operations: [operation], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis)
    }
}
