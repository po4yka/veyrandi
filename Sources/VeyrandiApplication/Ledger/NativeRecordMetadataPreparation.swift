import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeRecordPayeeChoice: Hashable, Sendable {
    case unchanged
    case none
    case existing(ScopedReference<Counterparty>)
    case new(String, CounterpartyRole)
}

public struct NativeRecordMetadataInput: Hashable, Sendable {
    public let original: LedgerEvent
    public var component: ScopedReference<EventComponent>
    public var payee: NativeRecordPayeeChoice
    public var note: String
    public var excludedFromReports: Bool
    public let operationID: UUID
    public let counterpartyID: EntityID<Counterparty>

    public init(original: LedgerEvent, component: ScopedReference<EventComponent>) {
        self.original = original
        self.component = component
        payee = .unchanged
        note = original.content.note ?? ""
        excludedFromReports = original.content.annotations.excludedFromReports
        operationID = UUID()
        counterpartyID = .init()
    }
}

public enum NativeRecordMetadataPreparation {
    public static func prepare(
        _ input: NativeRecordMetadataInput, book: LedgerBook, deviceID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        try input.original.metadata.require(spaceID: book.spaceID)
        try input.component.require(spaceID: book.spaceID)
        guard book.events.contains(input.original), input.original.metadata.state.isActive,
            input.original.content.annotations.transferTopology == .local,
            input.original.components.contains(where: { $0.id == input.component.id })
        else { throw DomainValidationError.conflict }
        let payee = try resolvePayee(input, book: book, at: instant)
        let event = try correctedEvent(input, payee: payee.reference)
        let expected = ExpectedLedgerRevision(
            target: .event(.init(spaceID: book.spaceID, id: event.id)), revision: input.original.metadata.revision)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, payee: payee.reference, deviceID: deviceID, at: instant),
                expectedRevisions: [expected]),
            operations: payee.created.map { [.counterparty($0), .event(event)] } ?? [.event(event)],
            authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return command
    }

    private static func resolvePayee(
        _ input: NativeRecordMetadataInput, book: LedgerBook, at instant: Date
    ) throws -> (reference: ScopedReference<Counterparty>?, created: Counterparty?) {
        switch input.payee {
        case .unchanged:
            return (input.original.components.first { $0.id == input.component.id }?.counterparty, nil)
        case .none: return (nil, nil)
        case .existing(let reference):
            try reference.require(spaceID: book.spaceID)
            guard book.catalog.counterparties.contains(where: { $0.id == reference.id && $0.metadata.state.isActive })
            else { throw DomainValidationError.missingReference("current payee") }
            return (reference, nil)
        case .new(let name, let role):
            let value = try Counterparty(
                id: input.counterpartyID, metadata: .init(spaceID: book.spaceID, createdAt: instant),
                name: name.trimmingCharacters(in: .whitespacesAndNewlines), roles: [role])
            return (.init(spaceID: book.spaceID, id: value.id), value)
        }
    }

    private static func correctedEvent(
        _ input: NativeRecordMetadataInput, payee: ScopedReference<Counterparty>?
    ) throws -> LedgerEvent {
        let original = input.original
        let components = try original.components.map { value in
            try EventComponent(
                id: value.id, metadata: value.metadata, purpose: value.purpose, amount: value.amount,
                counterparty: value.id == input.component.id ? payee : value.counterparty)
        }
        let annotations = original.content.annotations
        let note = input.note.trimmingCharacters(in: .whitespacesAndNewlines)
        return try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(
                components: components, movements: original.movements,
                classifications: original.content.classifications, tagLinks: original.content.tagLinks,
                annotations: .init(
                    note: note.isEmpty ? nil : note, conversionRates: annotations.conversionRates,
                    transferTopology: annotations.transferTopology, excludedFromReports: input.excludedFromReports,
                    place: annotations.place, settles: annotations.settles, refundLinks: annotations.refundLinks)))
    }

    private static func digest(
        _ input: NativeRecordMetadataInput, payee: ScopedReference<Counterparty>?, deviceID: UUID, at instant: Date
    ) throws -> String {
        let intent: [String]
        switch input.payee {
        case .unchanged: intent = ["unchanged"]
        case .none: intent = ["none"]
        case .existing: intent = ["existing"]
        case .new(let name, let role):
            intent = ["new", name.trimmingCharacters(in: .whitespacesAndNewlines), role.rawValue]
        }
        let fields =
            [
                input.original.metadata.spaceID.rawValue.uuidString, input.original.id.rawValue.uuidString,
                String(input.original.metadata.revision.rawValue), input.component.id.rawValue.uuidString,
                payee?.id.rawValue.uuidString ?? "", input.counterpartyID.rawValue.uuidString,
                input.note.trimmingCharacters(in: .whitespacesAndNewlines), String(input.excludedFromReports),
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ] + intent
        return SHA256.hash(data: try JSONEncoder().encode(fields)).map { String(format: "%02x", $0) }.joined()
    }
}
