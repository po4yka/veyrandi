public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredLifeBook {
    @Attribute(.unique) var id: String
    var contents: Data
    var pendingFunding: Data?
    init(id: String, contents: Data) { self.id = id; self.contents = contents }
}

public actor SwiftDataLifeBookStore: NativeLifeBookStore {
    private let container: ModelContainer
    private let linked: NativeRelatedLedger
    private let gate: LedgerStoreGate
    private let key: String
    private let spaceID: SpaceID
    private let storageAllowsSave: Bool

    public init(
        storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true, ledger: SwiftDataLedgerRepository? = nil
    ) throws {
        linked = .init(store: storeURL, ledger: ledger)
        gate = LedgerStoreGate.forStore(storeURL)
        key = spaceID.rawValue.uuidString
        self.spaceID = spaceID
        self.storageAllowsSave = storageAllowsSave
        let schema = Schema([StoredLifeBook.self])
        let configuration = ModelConfiguration(
            "LifeTools", schema: schema, url: storeURL, allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        let gate = gate
        container = try gate.withLock {
            try gate.requireActive(spaceID: spaceID)
            let opened = try ModelContainer(for: schema, configurations: [configuration])
            if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: storeURL) }
            return opened
        }
    }

    public func read() async throws -> NativeLifeBook {
        try linked.withBook(spaceID) { ledger in
            try gate.requireActive(spaceID: spaceID)
            let context = makeContext()
            let (stored, row) = try load(context, ledger: ledger)
            if storageAllowsSave, let row, row.pendingFunding != nil {
                row.contents = try Self.encode(stored)
                row.pendingFunding = nil
                try context.save()
            }
            guard let ledger else { return stored }
            return try stored.resolvingLinks(in: ledger).with(revision: stored.revision)
        }
    }

    public func save(_ book: NativeLifeBook, expectedRevision: Int) async throws -> NativeLifeBook {
        try linked.withBook(spaceID) { ledger in
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let context = makeContext()
            let current = try load(context, ledger: ledger)
            guard book.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            if let ledger, try book.resolvingLinks(in: ledger).with(revision: book.revision) != book {
                throw DomainValidationError.missingReference("related ledger record")
            }
            let accepted = book.with(revision: expectedRevision + 1)
            try accepted.validate()
            let bytes = try Self.encode(accepted)
            if let row = current.row {
                row.contents = bytes
                row.pendingFunding = nil
            } else {
                context.insert(StoredLifeBook(id: key, contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    static func install(_ book: NativeLifeBook, storeURL: URL, spaceID: SpaceID) throws {
        let store = try SwiftDataLifeBookStore(storeURL: storeURL, spaceID: spaceID)
        try store.gate.withLock {
            let context = store.makeContext()
            guard try context.fetch(FetchDescriptor<StoredLifeBook>()).isEmpty else {
                throw DomainValidationError.conflict
            }
            let initial = book.with(revision: 0)
            try initial.validate()
            context.insert(StoredLifeBook(id: store.key, contents: try encode(initial)))
            try context.save()
        }
    }

    private static func encode(_ book: NativeLifeBook) throws -> Data {
        let wire = LifeWireBook(book)
        _ = try wire.value()
        return try JSONEncoder().encode(wire)
    }

    nonisolated private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext, ledger: LedgerBook?) throws
        -> (value: NativeLifeBook, row: StoredLifeBook?)
    {
        let rows = try context.fetch(FetchDescriptor<StoredLifeBook>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (.empty, nil) }
        guard row.id == key else { throw LedgerPersistenceError.invalidArchive }
        let decoder = JSONDecoder()
        var book = try decoder.decode(LifeWireBook.self, from: row.contents).value()
        if let bytes = row.pendingFunding {
            guard let ledger else { throw DomainValidationError.missingReference("plan funding ledger") }
            let pending = try decoder.decode(PendingPlanFunding.self, from: bytes)
            let command = try pending.command.value(units: [:])
            if let receipt = ledger.receipt(for: command.identity.operationID) {
                guard receipt.command == command, let index = book.plans.firstIndex(where: { $0.id == pending.plan.id })
                else { throw DomainValidationError.conflict }
                book.plans[index] = try pending.plan.value()
                book.revision += 1
                try book.validate()
            }
        }
        return (book, row)
    }
}

private struct PendingPlanFunding: Codable {
    let command: LedgerWireCommand
    let plan: LifeWirePlan
}

extension SwiftDataLifeBookStore: NativeFundedPlanStore {
    public func saveFundedPlan(
        _ plan: NativePlan, expectedRevision: Int, funding: NativePlanFundingPrepared, at instant: Date
    ) async throws -> (book: NativeLifeBook, read: FinancialEngineRead) {
        guard let ledger = linked.ledger else { throw DomainValidationError.missingReference("plan funding ledger") }
        let cancellations = NativeCancelledCommandDisk(
            url: ledger.bookDirectory.appending(path: NativeLocalBookStore.discardedIntents.rawValue))
        return try LedgerStoreGate.withOrderedStores(ledger.writeStores + [linked.store, cancellations.url]) {
            try gate.requireActive(spaceID: spaceID)
            try Task.checkCancellation()
            let read = try ledger.readLocked(spaceID: spaceID)
            let context = makeContext()
            let current = try load(context, ledger: read.ledger)
            var book = try current.value.resolvingLinks(in: read.ledger).with(revision: current.value.revision)
            let command = funding.command
            if read.hasAcceptedReceipt(for: command, from: funding.expectedBasis) {
                guard book.revision > expectedRevision else { throw DomainValidationError.conflict }
                return (book, read)
            }
            guard read.basis == funding.expectedBasis, book.revision == expectedRevision, let row = current.row,
                let index = book.plans.firstIndex(where: { $0.id == plan.id }),
                try cancellations.lookup(command.identity.operationID, spaceID: spaceID) == nil
            else { throw DomainValidationError.conflict }
            try Self.requireFunding(command, for: plan, replacing: book.plans[index], in: read.ledger)
            row.contents = try Self.encode(current.value)
            book.plans[index] = plan
            book.revision += 1
            try book.validate()
            guard try book.resolvingLinks(in: read.ledger).with(revision: book.revision) == book else {
                throw DomainValidationError.conflict
            }
            let bytes = try Self.encode(book)
            let pending = PendingPlanFunding(command: .init(command), plan: .init(plan))
            guard try pending.command.value(units: [:]) == command, try pending.plan.value() == plan
            else { throw LedgerPersistenceError.invalidArchive }
            row.pendingFunding = try JSONEncoder().encode(pending)
            try context.save()
            let accepted = try ledger.applyLocked(command, expectedBasis: read.basis, at: instant)
            row.contents = bytes
            row.pendingFunding = nil
            try context.save()
            return (book, accepted.read)
        }
    }

    private static func requireFunding(
        _ command: LedgerCommand, for plan: NativePlan, replacing previous: NativePlan, in ledger: LedgerBook
    ) throws {
        guard plan.fundingTarget == previous.fundingTarget, plan.payments.starts(with: previous.payments) else {
            throw DomainValidationError.conflict
        }
        for operation in command.operations {
            guard case .reviewedPlanFundingUse(let review) = operation,
                ledger.planning.allocations.contains(where: {
                    $0.id == review.use.allocation.id && $0.target.id == plan.fundingTarget
                })
            else { throw DomainValidationError.conflict }
            switch review.use.kind {
            case .released:
                guard plan.status == .cancelled, previous.status != .cancelled else {
                    throw DomainValidationError.conflict
                }
            case .consumed(let reference):
                guard plan.payments.contains(where: { $0.component == reference.id && $0.role == .payment }) else {
                    throw DomainValidationError.conflict
                }
            case .reassigned: throw DomainValidationError.conflict
            }
        }
    }
}
