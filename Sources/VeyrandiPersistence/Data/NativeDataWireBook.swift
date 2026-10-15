import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDataWireOrigin: Codable {
    let archiveID: UUID
    let capturedAt: Date
    let source: NativeDataWireRead
    let inputs: NativeDataWireInputs
    let preferences: NativeDataWirePreferences
    let protectedRestores: [NativeProtectedRestoreWire]
    let deliveryHistory: [NativeDataDeliveryHistoryWire]
    init(_ value: NativeDataOriginalSource) throws {
        archiveID = value.archiveID
        capturedAt = value.capturedAt
        source = try .init(value.source)
        inputs = .init(value.inputs)
        preferences = .init(value.preferences)
        protectedRestores = value.protectedRestores.map(NativeProtectedRestoreWire.init)
        deliveryHistory = try value.deliveryHistory.map(NativeDataDeliveryHistoryWire.init)
    }
    func value() throws -> NativeDataOriginalSource {
        let read = try source.value()
        return try .init(
            archiveID: archiveID, capturedAt: capturedAt,
            book: .init(source: read, inputs: inputs.value(spaceID: read.basis.spaceID)),
            preferences: preferences.value(),
            evidence: .init(
                protectedRestores: protectedRestores.map { try $0.value() },
                deliveryHistory: deliveryHistory.map { try $0.value() }))
    }
}

struct NativeDataWireBook: Codable {
    let source: NativeDataWireRead
    let inputs: NativeDataWireInputs
    let importedSources: [NativeDataWireOrigin]
    init(_ value: NativeDataBookSnapshot) throws {
        source = try .init(value.source)
        inputs = .init(value.inputs)
        importedSources = try value.importedSources.map(NativeDataWireOrigin.init)
    }
    func value() throws -> NativeDataBookSnapshot {
        let read = try source.value()
        return try .init(
            source: read, inputs: inputs.value(spaceID: read.basis.spaceID),
            importedSources: importedSources.map { try $0.value() })
    }
}

struct NativeDataWireArchive: Codable {
    let format: String
    let id: UUID
    let capturedAt: Date
    let books: [NativeDataWireBook]
    let preferences: NativeDataWirePreferences
    let protectedRestores: [NativeProtectedRestoreWire]
    let deliveryHistory: [NativeDataDeliveryHistoryWire]
    init(_ value: NativeDataArchive) throws {
        format = "veyrandi-native-data"
        id = value.id
        capturedAt = value.capturedAt
        books = try value.books.map(NativeDataWireBook.init)
        preferences = .init(value.preferences)
        protectedRestores = value.protectedRestores.map(NativeProtectedRestoreWire.init)
        deliveryHistory = try value.deliveryHistory.map(NativeDataDeliveryHistoryWire.init)
    }
    func value() throws -> NativeDataArchive {
        guard format == "veyrandi-native-data" else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: id, capturedAt: capturedAt, books: books.map { try $0.value() }, preferences: preferences.value(),
            evidence: .init(
                protectedRestores: protectedRestores.map { try $0.value() },
                deliveryHistory: deliveryHistory.map { try $0.value() }))
    }
}
