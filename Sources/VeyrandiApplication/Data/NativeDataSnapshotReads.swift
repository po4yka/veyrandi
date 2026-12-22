import Foundation
import VeyrandiCore

extension NativeDataSnapshotService {
    func readBooks(
        _ selected: [SpaceID], registry current: NativeLocalRegistryRead, attachmentContent: Bool
    ) async throws -> [NativeDataBookSnapshot] {
        var books: [NativeDataBookSnapshot] = []
        for space in selected {
            try Task.checkCancellation()
            guard let descriptor = current.books.first(where: { $0.spaceID == space }) else {
                throw DomainValidationError.scopeMismatch
            }
            let source = try await resolveSource(space)
            guard source.spaceID == space else { throw DomainValidationError.scopeMismatch }
            let read = try await source.repository.read(spaceID: space)
            guard read.basis.spaceID == space, read.basis.storeID == descriptor.storeID,
                read.basis.principal == current.basis.principal
            else { throw DomainValidationError.scopeMismatch }
            let input = try await readInputs(source.inputs, source: read)
            let connectors = try await source.connectors.provenance(expectedBasis: read.basis)
            try connectors.requireValid(source: read)
            if selected.count > 1, case .restored = descriptor.location, !read.ledger.execution.purgedEventIDs.isEmpty {
                _ = try await registry.importedSources(spaceID: space)
            }
            let owners = read.ledger.attachableOwners.union(input.life.attachableOwners)
            let attachments =
                try await source.inputs.local.attachments?.archivedAttachments(
                    of: owners, includingContent: attachmentContent) ?? []
            let verified = try await source.repository.read(spaceID: space)
            guard read == verified else { throw DomainValidationError.conflict }
            books.append(
                try .init(
                    source: read, connectors: connectors, inputs: input.excludingPurgedEvents(in: read.ledger),
                    attachments: attachments))
        }
        var captured: [NativeDataBookSnapshot] = []
        for book in books {
            let provenance = try await registry.importedSources(spaceID: book.source.basis.spaceID)
            captured.append(
                try .init(
                    source: book.source, connectors: book.connectors, inputs: book.inputs,
                    importedSources: provenance, attachments: book.attachments))
        }
        return captured
    }

    private func readInputs(
        _ stores: NativeDataBookInputStores, source: FinancialEngineRead
    ) async throws -> NativeDataRetainedInputs {
        let space = source.basis.spaceID
        let drafts = try await stores.entry.read(spaceID: space)
        let planning = try await stores.planning.read(spaceID: space)
        let analysis = try await stores.analysis.records(
            spaceID: space, principal: source.basis.principal, storeID: source.basis.storeID)
        let reviews = try await stores.reviews.read(spaceID: space)
        let cancellations = try await stores.local.cancellations.cancelledCommands(spaceID: space)
        let overview = try await stores.local.overview.read(
            scope: .init(ownerID: source.basis.principal, spaceID: space))
        let purchases = try await stores.local.purchases?.read() ?? NativePurchaseBook()
        let life = try await stores.local.life?.read() ?? .empty
        return .init(
            drafts: drafts.sorted { $0.id.uuidString < $1.id.uuidString },
            analysis: analysis.sorted {
                $0.prepared.request.run.id.rawValue.uuidString < $1.prepared.request.run.id.rawValue.uuidString
            },
            commandReviews: reviews.sorted { $0.operationID.uuidString < $1.operationID.uuidString },
            planningDrafts: planning.sorted { $0.id.uuidString < $1.id.uuidString },
            local: .init(
                cancelledCommands: cancellations.sorted { $0.operationID.uuidString < $1.operationID.uuidString },
                overview: overview, purchases: purchases, life: life))
    }

    func readPreferences() async throws -> NativeDataPersonalPreferences {
        let presentation = preferences.presentation
        return try await .init(
            entry: preferences.entry.read(), currency: preferences.currency.read(),
            notifications: preferences.notifications.read(),
            presentation: .init(
                appearance: presentation.appearance.read(), interface: presentation.interface.read(),
                deviceAuthenticationEnabled: presentation.authenticationPreference()))
    }
}
