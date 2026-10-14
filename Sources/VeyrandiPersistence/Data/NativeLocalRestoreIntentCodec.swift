public import Foundation
public import VeyrandiApplication

/// Only the intent context is encoded here. Financial facts remain in the original encrypted backup.
public struct NativeLocalRestoreIntentCodec: NativeLocalRestoreIntentEncoding {
    public init() {}
    public func encode(_ review: NativeReviewedLocalRestore) throws -> Data {
        try Self.encoder.encode(NativeLocalRestoreIntentWire(review))
    }
    public func decode(_ bytes: Data, archive: NativeDataArchive) throws -> NativeReviewedLocalRestore {
        let wire = try JSONDecoder().decode(NativeLocalRestoreIntentWire.self, from: bytes)
        guard try Self.encoder.encode(wire) == bytes else { throw LedgerPersistenceError.invalidArchive }
        return try wire.value(archive: archive)
    }
    public func digest(_ review: NativeReviewedLocalRestore) throws -> Data {
        try NativeLocalRestoreReviewWire(review).digest()
    }
    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]; return encoder
    }
}
private struct NativeLocalRestoreIntentWire: Codable {
    let format: String
    let operationID: UUID
    let registry: NativeLocalRegistryReadWire
    let authority: NativeLocalRestoreAuthorityWire
    let destinations: [NativeLocalDestinationWire]
    init(_ value: NativeReviewedLocalRestore) {
        format = "veyrandi-native-restore-intent"
        operationID = value.operationID; registry = .init(value.registry); authority = .init(value.authority)
        destinations = value.destinations.map(NativeLocalDestinationWire.init)
    }
    func value(archive: NativeDataArchive) throws -> NativeReviewedLocalRestore {
        guard format == "veyrandi-native-restore-intent" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            operationID: operationID, archive: archive, registry: registry.value(), authority: authority.value(),
            destinations: destinations.map { try $0.value() })
    }
}
