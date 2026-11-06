import CryptoKit
import Foundation
import VeyrandiCore

/// One reviewed correction of current records: the digest covers the intent and each source revision.
enum NativeRecordCommand {
    static func correcting(  // swiftlint:disable:this function_parameter_count
        _ events: [LedgerEvent], adding added: [LedgerCommandOperation] = [], intent: [String], book: LedgerBook,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let sorted = events.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        let expected = try sorted.map { event -> ExpectedLedgerRevision in
            guard let source = book.events.first(where: { $0.id == event.id }) else {
                throw DomainValidationError.missingReference("selected record")
            }
            return .init(
                target: .event(.init(spaceID: book.spaceID, id: event.id)), revision: source.metadata.revision)
        }
        let values =
            intent + [
                book.spaceID.rawValue.uuidString, deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
            + zip(sorted, expected).flatMap { [$0.id.rawValue.uuidString, String($1.revision.rawValue)] }
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest(values), expectedRevisions: expected),
            operations: added + sorted.map { .event($0) }, authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }

    static func digest(_ values: [String]) -> String {
        // Encoding an array of strings cannot fail.
        let data = (try? JSONEncoder().encode(values)) ?? Data()
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// The same record identity with other content.
    static func event(_ event: LedgerEvent, _ edit: (LedgerEventContent) throws -> LedgerEventContent) throws
        -> LedgerEvent
    {
        try LedgerEvent(id: event.id, metadata: event.metadata, dates: event.dates, content: edit(event.content))
    }

    static func requireCurrent(_ event: LedgerEvent, in book: LedgerBook) throws {
        try event.metadata.require(spaceID: book.spaceID)
        guard book.events.contains(event), event.metadata.state.isActive else { throw DomainValidationError.conflict }
    }
}

extension LedgerEventContent {
    func with(
        movements: [AccountMovement]? = nil, classifications: [ClassificationSplit]? = nil, tagLinks: [TagLink]? = nil,
        annotations: LedgerEventAnnotations? = nil
    ) -> Self {
        .init(
            components: components, movements: movements ?? self.movements,
            classifications: classifications ?? self.classifications, tagLinks: tagLinks ?? self.tagLinks,
            annotations: annotations ?? self.annotations)
    }
}
