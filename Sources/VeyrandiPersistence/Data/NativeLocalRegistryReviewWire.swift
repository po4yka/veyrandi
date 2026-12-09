import CryptoKit
import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalCreationReviewWire: Encodable {
    let operationID: UUID
    let registry: NativeLocalRegistryReadWire
    let book: NativeLocalBookWire
    init(_ value: NativeReviewedLocalBookCreation) {
        operationID = value.operationID; registry = .init(value.registry); book = .init(value.book)
    }
    func digest() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(self)))
    }
}

struct NativeLocalDeletionReviewWire: Encodable {
    let operationID: UUID
    let registry: NativeLocalRegistryReadWire
    let source: LedgerWireCalculationBasis
    let replacement: LedgerWireCalculationBasis?
    init(_ value: NativeReviewedLocalBookDeletion) {
        operationID = value.operationID; registry = .init(value.registry)
        source = .init(value.source); replacement = value.replacement.map(LedgerWireCalculationBasis.init)
    }
    func digest() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(self)))
    }
}

struct NativeLocalSelectionReviewWire: Encodable {
    let operationID: UUID
    let registry: NativeLocalRegistryReadWire
    let source: LedgerWireCalculationBasis
    let target: LedgerWireCalculationBasis
    init(_ value: NativeReviewedLocalBookSelection) {
        operationID = value.operationID; registry = .init(value.registry)
        source = .init(value.source); target = .init(value.target)
    }
    func digest() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(self)))
    }
}

struct NativeLocalRestoreReviewWire: Codable {
    let operationID: UUID
    let archive: NativeDataWireArchive
    let registry: NativeLocalRegistryReadWire
    let authority: NativeLocalRestoreAuthorityWire
    let destinations: [NativeLocalDestinationWire]
    init(_ value: NativeReviewedLocalRestore) throws {
        operationID = value.operationID; archive = try .init(value.archive)
        registry = .init(value.registry); authority = .init(value.authority)
        destinations = value.destinations.map(NativeLocalDestinationWire.init)
    }
    func digest() throws -> Data {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(self)))
    }
    func value() throws -> NativeReviewedLocalRestore {
        try .init(
            operationID: operationID, archive: archive.value(), registry: registry.value(),
            authority: authority.value(),
            destinations: destinations.map { try $0.value() })
    }
}
