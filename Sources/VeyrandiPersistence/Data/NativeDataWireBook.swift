import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeDataWireOrigin: Codable {
    let archiveID: UUID
    let capturedAt: Date
    let eventBindings: [String: UUID]
    let connectorBindings: [NativeDataConnectorBindingWire]
    let source: NativeDataWireRead
    let inputs: NativeDataWireInputs
    let connectors: NativeConnectorProvenanceWire
    let preferences: NativeDataWirePreferences
    let protectedRestores: [NativePendingRestoreEvidenceWire]
    let deliveryHistory: [NativeDataDeliveryHistoryWire]
    init(_ value: NativeDataOriginalSource) throws {
        archiveID = value.archiveID
        capturedAt = value.capturedAt
        eventBindings = Dictionary(uniqueKeysWithValues: value.eventBindings.map { ($0.key.uuidString, $0.value) })
        connectorBindings = value.connectorBindings.map(NativeDataConnectorBindingWire.init)
        source = try .init(value.source)
        inputs = .init(value.inputs)
        connectors = .init(value.connectors)
        preferences = .init(value.preferences)
        protectedRestores = value.protectedRestores.map(NativePendingRestoreEvidenceWire.init)
        deliveryHistory = try value.deliveryHistory.map(NativeDataDeliveryHistoryWire.init)
    }
    func value() throws -> NativeDataOriginalSource {
        let read = try source.value()
        var events: [UUID: UUID] = [:]
        for (key, id) in eventBindings {
            guard let original = UUID(uuidString: key), original.uuidString == key else {
                throw LedgerPersistenceError.invalidArchive
            }
            events[original] = id
        }
        return try .init(
            context: .init(
                archiveID: archiveID, capturedAt: capturedAt,
                connectorBindings: connectorBindings.map { try $0.value() }, eventBindings: events),
            book: .init(
                source: read, connectors: connectors.value(), inputs: inputs.value(spaceID: read.basis.spaceID)),
            preferences: preferences.value(),
            evidence: .init(
                protectedRestores: protectedRestores.map { try $0.value() },
                deliveryHistory: deliveryHistory.map { try $0.value() }))
    }
}

struct NativeDataWireBook: Codable {
    let source: NativeDataWireRead
    let inputs: NativeDataWireInputs
    let connectors: NativeConnectorProvenanceWire
    let importedSources: NativePackedOrigins
    let attachments: [NativeDataAttachmentWire]
    init(_ value: NativeDataBookSnapshot) throws {
        source = try .init(value.source)
        inputs = .init(value.inputs)
        connectors = .init(value.connectors)
        importedSources = try NativePackedOrigins(value.importedSources)
        attachments = value.attachments.map(NativeDataAttachmentWire.init)
    }
    func value() throws -> NativeDataBookSnapshot {
        let read = try source.value()
        return try .init(
            source: read, connectors: connectors.value(), inputs: inputs.value(spaceID: read.basis.spaceID),
            importedSources: importedSources.sources(),
            attachments: attachments.map { try $0.value(spaceID: read.basis.spaceID) })
    }
}

struct NativeDataWireArchive: Codable {
    let format: String
    let id: UUID
    let capturedAt: Date
    let books: [NativeDataWireBook]
    let preferences: NativeDataWirePreferences
    let protectedRestores: [NativePendingRestoreEvidenceWire]
    let deliveryHistory: [NativeDataDeliveryHistoryWire]
    init(_ value: NativeDataArchive) throws {
        format = "veyrandi-native-data"
        id = value.id
        capturedAt = value.capturedAt
        books = try value.books.map(NativeDataWireBook.init)
        preferences = .init(value.preferences)
        protectedRestores = value.protectedRestores.map(NativePendingRestoreEvidenceWire.init)
        deliveryHistory = try value.deliveryHistory.map(NativeDataDeliveryHistoryWire.init)
    }
    func validateExpandedSize() throws {
        var remaining = NativeBackupLimits.retainedBytes
        for book in books {
            let count = book.importedSources.expandedBytes
            guard (0...remaining).contains(count) else { throw NativeBackupProtectionError.tooLarge }
            remaining -= count
        }
    }

    func value() throws -> NativeDataArchive {
        guard format == "veyrandi-native-data" else { throw LedgerPersistenceError.invalidArchive }
        try validateExpandedSize()
        return try .init(
            id: id, capturedAt: capturedAt, books: books.map { try $0.value() }, preferences: preferences.value(),
            evidence: .init(
                protectedRestores: protectedRestores.map { try $0.value() },
                deliveryHistory: deliveryHistory.map { try $0.value() }))
    }
}
