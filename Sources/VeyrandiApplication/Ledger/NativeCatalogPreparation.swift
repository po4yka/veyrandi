public import Foundation
public import VeyrandiCore

public enum NativeCatalogChange: Hashable, Sendable {
    case category(VeyrandiCore.Category)
    case tag(Tag)
    case counterparty(Counterparty)
    case categoryOrder([EntityID<VeyrandiCore.Category>])
}

/// Catalog edits use the same exact command, authority and replay boundary as financial edits.
public enum NativeCatalogPreparation {
    public static func prepare(
        _ change: NativeCatalogChange, read: FinancialEngineRead, deviceID: UUID, at instant: Date,
        operationID: UUID
    ) throws -> LedgerCommand {
        let context = NativeCatalogCommandContext(
            read: read, deviceID: deviceID, instant: instant, operationID: operationID)
        let parts = try parts(change, book: read.ledger)
        return try context.command(parts.operation, fields: parts.fields, expected: parts.expected)
    }

    private struct Parts {
        let operation: LedgerCommandOperation
        let fields: [String]
        let expected: [ExpectedLedgerRevision]
    }

    private static func parts(_ change: NativeCatalogChange, book: LedgerBook) throws -> Parts {
        switch change {
        case .category(let value): return try category(value, book: book)
        case .tag(let value): return try tag(value, book: book)
        case .counterparty(let value): return try payee(value, book: book)
        case .categoryOrder(let ids):
            return .init(
                operation: .reorderCategories(ids), fields: ["categoryOrder"] + ids.map { $0.rawValue.uuidString },
                expected: book.catalog.categories.map {
                    .init(target: .category(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
                })
        }
    }

    private static func category(_ value: VeyrandiCore.Category, book: LedgerBook) throws -> Parts {
        try NativeCatalogCommandContext.requireName(
            value.name, others: book.catalog.categories.filter { $0.id != value.id }.map(\.name))
        try value.metadata.require(spaceID: book.spaceID)
        let old = book.catalog.categories.first { $0.id == value.id }
        return try .init(
            operation: .category(value),
            fields: [
                "category", value.id.rawValue.uuidString, value.name, value.parent?.id.rawValue.uuidString ?? "",
                value.applicability.rawValue, value.icon.rawValue,
            ]
                + NativeCatalogCommandContext.fields(value.metadata),
            expected: NativeCatalogCommandContext.revision(
                .category(.init(spaceID: book.spaceID, id: value.id)), value.metadata, old?.metadata))
    }

    private static func tag(_ value: Tag, book: LedgerBook) throws -> Parts {
        try NativeCatalogCommandContext.requireName(
            value.name, others: book.catalog.tags.filter { $0.id != value.id }.map(\.name))
        try value.metadata.require(spaceID: book.spaceID)
        let old = book.catalog.tags.first { $0.id == value.id }
        return try .init(
            operation: .tag(value),
            fields: ["tag", value.id.rawValue.uuidString, value.name]
                + NativeCatalogCommandContext.fields(value.metadata),
            expected: NativeCatalogCommandContext.revision(
                .tag(.init(spaceID: book.spaceID, id: value.id)), value.metadata, old?.metadata))
    }

    private static func payee(_ value: Counterparty, book: LedgerBook) throws -> Parts {
        try NativeCatalogCommandContext.requireName(
            value.name, others: book.catalog.counterparties.filter { $0.id != value.id }.map(\.name))
        try value.metadata.require(spaceID: book.spaceID)
        let old = book.catalog.counterparties.first { $0.id == value.id }
        return try .init(
            operation: .counterparty(value),
            fields: ["payee", value.id.rawValue.uuidString, value.name] + value.roles.map(\.rawValue).sorted()
                + NativeCatalogCommandContext.fields(value.metadata),
            expected: NativeCatalogCommandContext.revision(
                .counterparty(.init(spaceID: book.spaceID, id: value.id)), value.metadata, old?.metadata))
    }
}
