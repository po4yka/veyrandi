import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

struct MacLife {
    let scope: NativeOverviewScope
    let book: NativeLifeBook
    let personal: Bool
    let jobs: [NativeJob]
}

extension MacLedger {
    func loadLife() async {
        guard let read, let repository, let store, let book = books.first(where: { $0.spaceID == read.basis.spaceID })
        else { return }
        let scope = NativeOverviewScope(ownerID: read.basis.principal, spaceID: read.basis.spaceID)
        do {
            let source = try SwiftDataLifeBookStore(
                storeURL: book.storeURL(.life, in: store.root), spaceID: book.spaceID, ledger: repository)
            let value = try await source.read()
            let personal = books.first { if case .current = $0.location { true } else { false } }
            let own = personal?.spaceID == book.spaceID
            var jobs = own ? value.jobs : []
            if !own, let personal {
                let location = personal.storeURL(.life, in: store.root)
                if FileManager.default.fileExists(atPath: location.path) {
                    let other = try SwiftDataLifeBookStore(
                        storeURL: location, spaceID: personal.spaceID, storageAllowsSave: false)
                    jobs = try await other.read().jobs
                }
            }
            guard self.repository === repository, self.read?.basis.principal == scope.ownerID else { return }
            if let life, life.scope == scope, life.book.revision > value.revision { return }
            life = MacLife(scope: scope, book: value, personal: own, jobs: jobs)
            lifeFailed = false
        } catch {
            guard self.repository === repository else { return }
            lifeFailed = true
        }
    }

    func saveLife(_ value: NativeLifeBook, scope: NativeOverviewScope) async -> Bool {
        await persistLife(scope: scope, revision: value.revision) { source in
            try await source.save(value, expectedRevision: value.revision)
        }
    }

    func savePaymentPlan(_ next: NativePlan, in source: MacLife, funding: NativePlanFundingPrepared?) async -> Bool {
        guard let session, !lifeFailed, life?.scope == source.scope,
            life?.book.revision == source.book.revision
        else { return false }
        if let funding {
            return await persistLife(scope: source.scope, revision: source.book.revision) { store in
                try await session.saveFundedPlan(
                    next, revision: source.book.revision, funding: funding, at: Date(), store: store)
            }
        }
        if source.book.plans.contains(next) { return true }
        return await updateLife(source) { book in
            guard let index = book.plans.firstIndex(where: { $0.id == next.id }) else {
                throw DomainValidationError.conflict
            }
            book.plans[index] = next
        }
    }

    private func persistLife(
        scope: NativeOverviewScope, revision: Int, write: (SwiftDataLifeBookStore) async throws -> NativeLifeBook
    ) async -> Bool {
        guard canSave, !lifeFailed, life?.scope == scope, let store, let repository,
            read?.basis.principal == scope.ownerID, read?.basis.spaceID == scope.spaceID,
            life?.book.revision == revision, let book = books.first(where: { $0.spaceID == scope.spaceID })
        else { return false }
        var saved = false
        await changeRecords {
            do {
                let source = try SwiftDataLifeBookStore(
                    storeURL: book.storeURL(.life, in: store.root), spaceID: scope.spaceID, ledger: repository)
                let accepted = try await write(source)
                guard self.repository === repository, let life, life.scope == scope else { return false }
                self.life = MacLife(
                    scope: scope, book: accepted, personal: life.personal,
                    jobs: life.personal ? accepted.jobs : life.jobs)
                saved = true
                return true
            } catch {
                await loadLife()
                return false
            }
        }
        return saved
    }
}
