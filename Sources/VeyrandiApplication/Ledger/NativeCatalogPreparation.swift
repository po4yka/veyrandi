import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeCatalogChange: Hashable, Sendable {
    case category(VeyrandiCore.Category)
    case tag(Tag)
    case categoryOrder([EntityID<VeyrandiCore.Category>])
}

/// Catalog edits use the same exact command, authority and replay boundary as financial edits.
public enum NativeCatalogPreparation {
    public static func prepare(
        _ change: NativeCatalogChange, read: FinancialEngineRead, deviceID: UUID, at instant: Date,
        operationID: UUID
    ) throws -> LedgerCommand {
        let book = read.ledger
        let operation: LedgerCommandOperation
        let expected: [ExpectedLedgerRevision]
        let fields: [String]
        switch change {
        case .category(let value):
            try requireName(value.name, others: book.catalog.categories.filter { $0.id != value.id }.map(\.name))
            try value.metadata.require(spaceID: book.spaceID)
            let old = book.catalog.categories.first { $0.id == value.id }
            expected = try revision(
                .category(.init(spaceID: book.spaceID, id: value.id)), value.metadata, old?.metadata)
            operation = .category(value)
            fields = [
                "category", value.id.rawValue.uuidString, value.name, value.parent?.id.rawValue.uuidString ?? "",
                value.applicability.rawValue, String(value.metadata.state.isActive),
            ]
        case .tag(let value):
            try requireName(value.name, others: book.catalog.tags.filter { $0.id != value.id }.map(\.name))
            try value.metadata.require(spaceID: book.spaceID)
            let old = book.catalog.tags.first { $0.id == value.id }
            expected = try revision(.tag(.init(spaceID: book.spaceID, id: value.id)), value.metadata, old?.metadata)
            operation = .tag(value)
            fields = ["tag", value.id.rawValue.uuidString, value.name, String(value.metadata.state.isActive)]
        case .categoryOrder(let ids):
            operation = .reorderCategories(ids)
            expected = book.catalog.categories.map {
                .init(target: .category(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
            }
            fields = ["categoryOrder"] + ids.map { $0.rawValue.uuidString }
        }
        return try command(
            operation, fields: fields, expected: expected,
            context: .init(
                book: book, deviceID: deviceID, instant: instant, operationID: operationID))
    }
}

extension NativeCatalogPreparation {
    private struct Context {
        let book: LedgerBook
        let deviceID: UUID
        let instant: Date
        let operationID: UUID
    }

    private static func command(
        _ operation: LedgerCommandOperation, fields: [String], expected: [ExpectedLedgerRevision], context: Context
    ) throws -> LedgerCommand {
        let payload =
            fields + [
                context.book.spaceID.rawValue.uuidString, context.deviceID.uuidString,
                String(context.instant.timeIntervalSinceReferenceDate),
            ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(payload)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: context.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [operation], authorDeviceID: context.deviceID, detailedHistory: true)
        _ = try context.book.applying(command, at: context.instant)
        return command
    }

    private static func revision(
        _ target: LedgerEntityReference, _ proposed: RecordMetadata, _ old: RecordMetadata?
    ) throws -> [ExpectedLedgerRevision] {
        guard old == nil || old?.revision == proposed.revision else { throw DomainValidationError.conflict }
        return old.map { [.init(target: target, revision: $0.revision)] } ?? []
    }

    private static func requireName(_ name: String, others: [String]) throws {
        guard DomainText.label(name, maximumLength: 80) == name else {
            throw DomainValidationError.invalidValue("catalog name")
        }
        guard
            !others.contains(where: {
                $0.compare(name, options: [.caseInsensitive], locale: .init(identifier: "en_US_POSIX")) == .orderedSame
            })
        else { throw DomainValidationError.conflict }
    }
}
