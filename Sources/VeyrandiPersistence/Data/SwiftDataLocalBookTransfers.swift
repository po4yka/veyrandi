public import Foundation
import SwiftData
public import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry: NativeBookTransfers {
    public func transferBooks(at instant: Date) async throws -> [NativeTransferBook] {
        let inventory = try await read()
        let access = NativeSpaceAccessDisk(root: root)
        let unopened = try await unopenedSpaces()
        var books: [NativeTransferBook] = []
        for descriptor in inventory.books {
            let url = descriptor.ledgerURL(in: root)
            let value = try LedgerStoreGate.withOrderedStores([url, access.file(descriptor.spaceID)]) {
                () -> NativeTransferBook? in
                let record = try access.read(spaceID: descriptor.spaceID)
                if let record, record.standing != .active || !record.allows(.create, at: instant) { return nil }
                try LedgerStoreGate.forStore(url).requireActive(spaceID: descriptor.spaceID)
                let source: FinancialEngineRead
                do {
                    source = try NativeLocalDataDisk.read(url: url, spaceID: descriptor.spaceID, owner: owner)
                } catch  where unopened[descriptor.spaceID] != nil { return nil }
                return try NativeTransferBook(book: descriptor, read: source, authority: record)
            }
            if let value { books.append(value) }
        }
        return books
    }

    public func commitTransfer(_ review: NativeBookTransfer, at now: Date) async throws {
        guard storageAllowsSave else { throw LedgerPersistenceError.readOnly }
        let inventory = try await read()
        guard let source = inventory.books.first(where: { $0.spaceID == review.outgoing.basis.spaceID }),
            let destination = inventory.books.first(where: { $0.spaceID == review.incoming.basis.spaceID })
        else { throw DomainValidationError.missingReference("transfer books") }
        let access = NativeSpaceAccessDisk(root: root)
        let sides = [(source, review.outgoing), (destination, review.incoming)]
        let repositories = try sides.map { descriptor, _ in
            try SwiftDataLedgerRepository(
                storeURL: descriptor.ledgerURL(in: root), spaceID: descriptor.spaceID, localOwner: owner,
                access: access,
                clock: { now })
        }
        let gates = [registryURL] + repositories.map(\.storeURL) + sides.map { access.file($0.0.spaceID) }
        try LedgerStoreGate.withOrderedStores(gates) {
            guard let current = try load(makeContext())?.value.read,
                current.books.contains(source), current.books.contains(destination)
            else { throw DomainValidationError.conflict }
            let decision = try LedgerTransferDecision(review)
            let receiptURL = LedgerTransferDecision.url(for: decision.correlation, in: root)
            for (descriptor, _) in sides { try access.require(.create, spaceID: descriptor.spaceID, at: now) }
            if FileManager.default.fileExists(atPath: receiptURL.path) {
                guard
                    try JSONDecoder().decode(LedgerTransferDecision.self, from: Data(contentsOf: receiptURL))
                        == decision
                else {
                    throw DomainValidationError.conflict
                }
                return
            }
            let authorities = try Dictionary(
                uniqueKeysWithValues: sides.map { descriptor, side in
                    let record = try access.read(spaceID: descriptor.spaceID)
                    guard record == side.authority else { throw DomainValidationError.conflict }
                    return (descriptor.spaceID, Revision(record?.generation ?? 0))
                })
            try review.correlation.requireAuthority(authorities)
            try review.correlation.requireSideEvents(source: review.outgoing.event, destination: review.incoming.event)
            try stage(sides, in: repositories, review: review, decision: decision)
            try FileManager.default.createDirectory(
                at: receiptURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
            try observer?(.beforeSave)
            try Task.checkCancellation()
            try decision.save(to: receiptURL)
            try observer?(.afterSaveBeforeAcknowledgement)
        }
    }
    private func stage(
        _ sides: [(NativeLocalBook, NativeBookTransferSide)], in repositories: [SwiftDataLedgerRepository],
        review: NativeBookTransfer, decision: LedgerTransferDecision
    ) throws {
        for (index, entry) in sides.enumerated() {
            let repository = repositories[index]
            let (descriptor, side) = entry
            let verified = try repository.readLocked(spaceID: descriptor.spaceID)
            guard verified.basis == side.basis else { throw DomainValidationError.conflict }
            _ = try verified.ledger.applying(side.command, at: review.instant)
            let nested: Bool = if case .restored = descriptor.location { true } else { false }
            let prepared = try LedgerPreparedTransfer(
                nestedBook: nested, correlation: decision.correlation, outgoing: index == 0,
                generation: verified.basis.storeGeneration.rawValue, instant: review.instant,
                command: NativeLedgerJSON.encode(side.command))
            try repository.stageTransfer(prepared)
        }
    }

}

extension SwiftDataLedgerRepository {
    nonisolated func stageTransfer(_ prepared: LedgerPreparedTransfer) throws {
        let context = makeContext()
        let current = try load(context)
        guard let record = current.record, record.newestOrder < NativeSyncCommand.maximumOrder else {
            throw DomainValidationError.invalidState("transfer ledger")
        }
        record.preparedTransfer = try JSONEncoder().encode(prepared)
        try context.save()
    }
}
