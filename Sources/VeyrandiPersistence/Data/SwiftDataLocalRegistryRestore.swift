import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    func accept(
        _ source: NativeLocalRestoreSource, at instant: Date
    ) throws -> NativeLocalRestoreAcceptance {
        let review = source.review
        let context = makeContext()
        try Task.checkCancellation()
        guard let retained = try load(context) else { throw DomainValidationError.conflict }
        try source.requireRegistry(retained.value)
        try requireNotCancelledRestore(review.operationID, basis: retained.value)
        let digest = try NativeLocalRestoreReviewWire(review).digest()
        let currentAuthority = try source.matches(retained.value.read)
        if let prior = retained.value.receipts.first(where: { $0.operationID == review.operationID }) {
            guard prior.canonicalDigest == digest else { throw DomainValidationError.conflict }
            return .init(receipt: prior, registry: retained.value.read)
        }
        try retained.value.requireUnusedOperation(review.operationID)
        guard currentAuthority, retained.value.read == review.registry else {
            throw DomainValidationError.conflict
        }
        try retained.value.requireFreshDestinations(review)
        _ = try NativeDataArchiveCodec.encode(review.archive)
        try review.archive.requireAttachmentContent()
        let staging = try reserveStaging(review, digest: digest, context: context)
        var owned: [URL] = []; var saved = false
        do {
            try NativeLocalRestoreInstaller(root: root, owner: owner).install(
                review, binding: staging.binding, owned: &owned)
            let receipt = try NativeLocalRestoreReceipt(
                operationID: review.operationID, canonicalDigest: digest, acceptedAt: instant,
                destinations: review.destinations, unopenedSpaceID: source.unopenedSpaceID)
            let next = try restoredRegistry(retained.value.read, destinations: review.destinations)
            let value = NativeLocalRegistryContents(
                read: next, receipts: retained.value.receipts + [receipt], selections: retained.value.selections,
                retiredRestores: retained.value.retiredRestores, deletions: retained.value.deletions,
                creations: retained.value.creations, retiredCreations: retained.value.retiredCreations)
            retained.record.contents = try encode(value)
            context.delete(staging)
            try observer?(.beforeSave); try Task.checkCancellation(); try context.save()
            saved = true
            try observer?(.afterSaveBeforeAcknowledgement)
            return .init(receipt: receipt, registry: next)
        } catch {
            if !saved {
                context.rollback()
                for directory in owned {
                    try NativeRestoreStagingDisk.remove(directory: directory, binding: staging.binding)
                }
            }
            throw error
        }
    }

    private func restoredRegistry(
        _ previous: NativeLocalRegistryRead, destinations: [NativeLocalRestoreDestination]
    ) throws -> NativeLocalRegistryRead {
        try .init(
            basis: .init(
                storeID: previous.basis.storeID, principal: owner.id, revision: previous.basis.revision.advanced()),
            books: previous.books + destinations.map(\.book), selectedSpaceID: destinations[0].book.spaceID)
    }
}

private struct NativeLocalRestoreInstaller {
    let root: URL
    let owner: LocalIdentity

    func install(_ review: NativeReviewedLocalRestore, binding: Data, owned: inout [URL]) throws {
        let parent = root.appending(path: "books", directoryHint: .isDirectory)
        try NativeBookDirectory.create(parent, withParents: true)
        for (original, destination) in zip(review.archive.books, review.destinations) {
            let directory = destination.book.directoryURL(in: root)
            guard directory.deletingLastPathComponent().resolvingSymlinksInPath() == parent
            else { throw DomainValidationError.conflict }
            try NativeRestoreStagingDisk.prepare(directory: directory, binding: binding)
            owned.append(directory)
            let restored = try LedgerRestore.rebuild(original.source.ledger, destination: destination.book.spaceID)
            _ = try NativeLocalDataDisk.install(
                restoration: restored, descriptor: destination.book, root: root, owner: owner)
            try SwiftDataOverviewStore.install(
                original.inputs.overview.restoring(using: restored, ownerID: owner.id),
                storeURL: destination.book.storeURL(.overview, in: root))
            try SwiftDataPurchaseDecisionStore.install(
                original.inputs.purchases.restoring(from: original.source.basis.spaceID, using: restored),
                storeURL: destination.book.storeURL(.purchases, in: root), spaceID: destination.book.spaceID)
            try SwiftDataLifeBookStore.install(
                original.inputs.life.restoring(from: original.source.basis.spaceID, using: restored),
                storeURL: destination.book.storeURL(.life, in: root), spaceID: destination.book.spaceID)
            try SwiftDataAttachmentStore.install(
                original.attachments.map { try $0.restoring(from: original.source.basis.spaceID, using: restored) },
                storeURL: destination.book.storeURL(.attachments, in: root), spaceID: destination.book.spaceID)
            let eventBindings = try Dictionary(
                uniqueKeysWithValues: original.source.ledger.events.map { event in
                    let source = ScopedReference<LedgerEvent>(spaceID: original.source.basis.spaceID, id: event.id)
                    return (event.id.rawValue, try restored.reference(for: source).id.rawValue)
                })
            let origin = try NativeDataOriginalSource(
                context: .init(
                    archiveID: review.archive.id, capturedAt: review.archive.capturedAt,
                    connectorBindings: connectorBindings(original, restored: restored), eventBindings: eventBindings),
                book: original, preferences: review.archive.preferences,
                evidence: .init(
                    protectedRestores: review.archive.protectedRestores.filter {
                        $0.sourceSpaceID == nil || $0.sourceSpaceID == original.source.basis.spaceID
                    },
                    deliveryHistory: review.archive.deliveryHistory.filter {
                        $0.facts.contains(where: { $0.basis.spaceID == original.source.basis.spaceID })
                    }))
            try NativeLocalProvenanceDisk.install(
                try original.importedSources.map { try $0.remappingConnectorDestinations(using: restored) } + [origin],
                book: destination.book, root: root)
        }
    }
    private func connectorBindings(
        _ source: NativeDataBookSnapshot, restored: LedgerRestoredBook
    ) throws -> [NativeDataConnectorBinding] {
        try source.connectors.connections.flatMap { connection in
            try connection.bindings.map { binding in
                let reference = ScopedReference<AccountUnit>(
                    spaceID: source.source.basis.spaceID, id: .init(binding.unitID))
                return try NativeDataConnectorBinding(
                    connectionID: connection.connectionID, externalAccountID: binding.externalAccountID,
                    source: reference, destination: restored.reference(for: reference),
                    currency: Currency(code: binding.currency))
            }
        }
    }

}
