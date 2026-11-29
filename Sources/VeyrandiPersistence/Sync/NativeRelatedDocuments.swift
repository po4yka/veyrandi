import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeRelatedDocuments {
    enum Value: Equatable {
        case life(NativeLifeBook)
        case purchases(NativePurchaseBook)
        case overview(NativeOverviewState)
        case attachments([NativeArchivedAttachment])

        var bytes: Data {
            get throws {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.sortedKeys]
                switch self {
                case .life(let value): return try encoder.encode(LifeWireBook(value))
                case .purchases(let value): return try encoder.encode(PurchaseWireBook(value))
                case .overview(let value): return try encoder.encode(NativeOverviewWireState(value))
                case .attachments(let values): return try encoder.encode(values.map(NativeDataAttachmentWire.init))
                }
            }
        }

        var isEmpty: Bool {
            get throws {
                switch self {
                case .life(let value): return value == .empty
                case .purchases(let value): return value == NativePurchaseBook()
                case .overview(let value): return try value == NativeOverviewState(scope: value.scope)
                case .attachments(let values): return values.isEmpty
                }
            }
        }
    }

    struct Read {
        let value: Value
        let revision: UInt64
    }

    let life: SwiftDataLifeBookStore
    let purchases: SwiftDataPurchaseDecisionStore
    let overview: SwiftDataOverviewStore
    let attachments: SwiftDataAttachmentStore
    let read: FinancialEngineRead

    init(ledger: SwiftDataLedgerRepository, read: FinancialEngineRead) throws {
        self.read = read
        let directory = ledger.storeURL.deletingLastPathComponent()
        func url(_ store: NativeLocalBookStore) -> URL { directory.appending(path: store.rawValue) }
        let space = read.ledger.spaceID
        life = try .init(storeURL: url(.life), spaceID: space, ledger: ledger)
        purchases = try .init(storeURL: url(.purchases), spaceID: space, ledger: ledger)
        overview = try .init(storeURL: url(.overview), ledger: ledger)
        attachments = try .init(storeURL: url(.attachments), spaceID: space, ledger: ledger)
    }

    var scope: NativeOverviewScope { .init(ownerID: read.basis.principal, spaceID: read.ledger.spaceID) }

    func local(_ object: NativeRelatedObject) async throws -> Read {
        let book = read.ledger
        switch object {
        case .life:
            let value = try await life.read()
            return try .init(value: .life(lifeDocument(value)), revision: UInt64(value.revision))
        case .purchases:
            let value = try await purchases.read()
            return try .init(value: .purchases(value.resolvingLinks(in: book)), revision: value.revision.rawValue)
        case .overview:
            let value = try await overview.read(scope: scope)
            return try .init(
                value: .overview(value.resolvingLinks(in: book, owner: .init(book.spaceID.rawValue))),
                revision: value.revision.rawValue)
        case .attachments:
            return try await .init(
                value: .attachments(
                    attachments.archivedAttachments(
                        of: book.attachableOwners,
                        includingContent: false)), revision: 0)
        case .blob: throw LedgerPersistenceError.invalidArchive
        }
    }

    func decode(_ data: Data, object: NativeRelatedObject) throws -> Value {
        let decoder = JSONDecoder(), book = read.ledger
        switch object {
        case .life:
            return try .life(lifeDocument(decoder.decode(LifeWireBook.self, from: data).value()))
        case .purchases:
            let value = try decoder.decode(PurchaseWireBook.self, from: data).value()
            return try .purchases(value.resolvingLinks(in: book))
        case .overview:
            let value = try decoder.decode(NativeOverviewWireState.self, from: data).value()
            return try .overview(value.resolvingLinks(in: book, owner: .init(book.spaceID.rawValue)))
        case .attachments:
            let values = try decoder.decode([NativeDataAttachmentWire].self, from: data).map {
                try $0.value(spaceID: book.spaceID)
            }
            guard Set(values.map(\.attachment.id)).count == values.count, values.allSatisfy({ $0.content == nil })
            else { throw LedgerPersistenceError.invalidArchive }
            let owners = book.attachableOwners
            return .attachments(
                values.filter { owners.contains($0.attachment.owner) }.sorted {
                    $0.attachment.id.rawValue.uuidString < $1.attachment.id.rawValue.uuidString
                })
        case .blob: throw LedgerPersistenceError.invalidArchive
        }
    }

    private func lifeDocument(_ value: NativeLifeBook) throws -> NativeLifeBook {
        var copy = try value.resolvingLinks(in: read.ledger)
        for index in copy.shoppingLists.indices { copy.shoppingLists[index].pendingCheckout = nil }
        return copy
    }

    func install(_ remote: Value, replacing previous: Read) async throws {
        switch remote {
        case .life(var value):
            let live = try await life.read()
            guard UInt64(live.revision) == previous.revision else { throw DomainValidationError.conflict }
            for list in live.shoppingLists where list.pendingCheckout != nil {
                guard let index = value.shoppingLists.firstIndex(where: { $0.id == list.id }) else {
                    throw DomainValidationError.conflict
                }
                value.shoppingLists[index].pendingCheckout = list.pendingCheckout
            }
            _ = try await life.save(value.with(revision: live.revision), expectedRevision: live.revision)
        case .purchases(let value):
            let revision = Revision(previous.revision)
            _ = try await purchases.save(value.with(revision: revision), expectedRevision: revision)
        case .overview(let value):
            let revision = Revision(previous.revision)
            let local = try value.resolvingLinks(in: read.ledger, owner: scope.ownerID).replacing(revision: revision)
            _ = try await overview.save(local, expectedRevision: revision)
        case .attachments(let values):
            guard case .attachments(let expected) = previous.value else { throw LedgerPersistenceError.invalidArchive }
            try await attachments.applyMetadata(values, replacing: expected, owners: read.ledger.attachableOwners)
        }
    }
}
