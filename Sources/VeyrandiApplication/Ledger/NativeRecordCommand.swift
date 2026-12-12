import Foundation
import VeyrandiCore

enum NativeRecordCommand {
    static func correcting(  // swiftlint:disable:this function_parameter_count
        _ events: [LedgerEvent], adding added: [LedgerCommandOperation] = [], intent: [String], book: LedgerBook,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let sorted = events.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
        let expected = try sorted.map { event -> ExpectedLedgerRevision in
            guard let source = book.event(id: event.id) else {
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
            identity: .init(
                operationID: operationID, payloadDigest: try CommandFingerprint.digest(values),
                expectedRevisions: expected),
            operations: added + sorted.map { .event($0) }, authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }

    static func event(_ event: LedgerEvent, _ edit: (LedgerEventContent) throws -> LedgerEventContent) throws
        -> LedgerEvent
    {
        try LedgerEvent(id: event.id, metadata: event.metadata, dates: event.dates, content: edit(event.content))
    }

    static func requireCurrent(_ event: LedgerEvent, in book: LedgerBook) throws {
        try event.metadata.require(spaceID: book.spaceID)
        guard book.event(id: event.id) == event, event.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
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
