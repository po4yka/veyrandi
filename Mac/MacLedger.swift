import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

@MainActor @Observable
final class MacLedger {
    private(set) var session: NativeLedgerSession?
    var read: FinancialEngineRead? { session?.financialRead }
    private(set) var bookReadFailed = false
    private(set) var canWrite = false
    let entries = MacWindowEntries()

    func accept(_ current: FinancialEngineRead) async throws {
        guard let session else { throw DomainValidationError.conflict }
        try await session.acceptExternalRead(current)
        bookReadFailed = false
        updateAccess()
    }

    private func updateAccess() {
        guard let store, let read else { canWrite = false; return }
        do {
            let access = try NativeSpaceAccessDisk(root: store.root).read(spaceID: read.ledger.spaceID)
            canWrite = access?.canWrite ?? (read.basis.principal == store.owner.id)
        } catch {
            canWrite = false
            bookReadFailed = true
        }
    }
    private(set) var busy = false { didSet { resumePendingReload() } }
    private(set) var openFailed = false
    private var repository: SwiftDataLedgerRepository?
    private var store: MacBookStore?
    private(set) var entrySession: MacEntrySession?
    var pendingEntry: NativeReviewedLedgerCommand? { entrySession?.pendingEntry }
    var retentionUnknown: Bool { entrySession?.retentionUnknown == true }
    var recoveryFailed: Bool { entrySession?.recoveryFailed == true }
    private var engine: NativeSyncEngine?
    private(set) var care: NativeSyncCare?
    private(set) var books: [NativeLocalBook] = []
    private(set) var status = NativeSyncStatus.off
    private(set) var syncFailure: NativeSyncError?
    private(set) var syncing = false { didSet { resumePendingReload() } }
    private var agentRefresh = MacLedgerRefresh()
    private(set) var proposals: [NativeAgentProposal] = []
    private(set) var imports: [NativeHistoryContent] = []
    @ObservationIgnored private var proposalRead = UUID()
    private var proposalReadFailed = false
    private var syncAfterSave = false
    var syncPanel: UUID?
    let monitoring = MacLedgerMonitoring()

    func open() async {
        guard read == nil, !busy else { return }
        busy = true
        openFailed = false
        defer { busy = false }
        do {
            let store = try await MacBookStore.open()
            self.store = store
            try await load(try await store.registry.read(), from: store)
        } catch { openFailed = true }
    }

    private func load(_ registry: NativeLocalRegistryRead, from store: MacBookStore) async throws {
        books = registry.books
        guard let book = registry.books.first(where: { $0.spaceID == registry.selectedSpaceID })
        else { throw DomainValidationError.missingReference("book") }
        await install(try await store.mount(book), from: store)
    }

    private func install(_ mount: MacBookStore.Mount, from store: MacBookStore) async {
        proposalRead = UUID()
        proposals = []
        imports = []
        proposalReadFailed = false
        entrySession = MacEntrySession(mount: mount, deviceID: store.deviceID)
        repository = mount.repository
        engine = mount.engine
        care = mount.engine.map { NativeSyncCare(engine: $0) { [weak self] in await self?.refresh() } }
        status = .off
        syncFailure = nil
        openFailed = false
        #if DEBUG
            await store.prepareSynthetic(mount.engine)
        #endif
        session = mount.session
        bookReadFailed = false
        updateAccess()
        await entries.install(mount.session)
        await refreshProposals()
        await reloadStatus()
    }

    func exportRequest(for basis: CalculationReadBasis) -> NativeRecordExport? {
        guard let store, let repository, read?.basis == basis, !bookReadFailed else { return nil }
        return NativeRecordExport(basis: basis, access: NativeSpaceAccessDisk(root: store.root), now: Date.init) {
            try await repository.read(spaceID: basis.spaceID)
        }
    }

    var agentRoot: URL? { store?.root }

    func reload() async {
        guard agentRefresh.request(whileBusy: changingBook) else { return }
        guard let repository, let space = read?.ledger.spaceID else { return }
        busy = true
        do {
            try await accept(repository.read(spaceID: space))
        } catch {
            bookReadFailed = true
            record(error)
        }
        await refreshProposals()
        busy = false
        await sync()
    }

    private func resumePendingReload() {
        guard agentRefresh.take(whileBusy: changingBook) else { return }
        Task { await reload() }
    }

    private func reloadStatus() async {
        guard let engine else { return }
        do { status = try await engine.status() } catch { record(error) }
    }

    func select(_ space: SpaceID) async {
        guard !changingBook, !retentionUnknown, let store, let read, space != read.ledger.spaceID,
            let book = books.first(where: { $0.spaceID == space })
        else { return }
        busy = true
        do {
            let review = try await store.registry.prepareSelection(spaceID: space, source: read.basis)
            let candidate = try await store.mount(book)
            books = try await store.registry.select(review, at: Date()).registry.books
            await install(candidate, from: store)
        } catch { record(error) }
        busy = false
        await sync()
    }

    private func record(_ error: any Error) {
        if !(error is CancellationError) { syncFailure = error as? NativeSyncError ?? .transport }
    }
}

extension MacLedger {
    func changeRecords(_ work: () async throws -> Bool) async rethrows {
        busy = true
        defer { busy = false; updateAccess() }
        if try await work() { scheduleEntrySync() }
    }

    private func scheduleEntrySync() {
        guard status.enabled else { return }
        syncAfterSave = true
        Task { await sync() }
    }
}

extension MacLedger {
    func enable() async -> NativeSyncRecoveryKit? {
        guard !changingBook, let engine else { return nil }
        busy = true
        defer { busy = false }
        do {
            let kit = try await engine.enable()
            syncFailure = nil
            await reloadStatus()
            return kit
        } catch { record(error); return nil }
    }

    func join(_ text: String) async {
        guard !changingBook, !retentionUnknown, let store, let engine else { return }
        busy = true
        do {
            let kit = try NativeSyncRecoveryKit(text: text)
            if kit.spaceID == engine.spaceID {
                try await engine.join(kit)
            } else if let remote = try store.engine(for: kit.spaceID, repository: nil) {
                let registry = try await store.registry.joinSyncedBook(kit, using: remote, now: Date.init)
                try await load(registry, from: store)
            }
            syncFailure = nil
            await reloadStatus()
        } catch { record(error); busy = false; return }
        busy = false
        await sync()
    }

    func disable() async {
        guard !changingBook, let engine else { return }
        busy = true
        defer { busy = false }
        do {
            try await engine.disable()
            status = .off
            syncFailure = nil
        } catch { record(error) }
    }

    func sync(choice: NativeRelatedChoice? = nil) async {
        guard !busy, !syncing, status.enabled, let repository, let engine else { return }
        syncing = true
        defer { syncing = false }
        repeat {
            syncAfterSave = false
            do {
                status = try await engine.sync(relatedChoice: choice)
                syncFailure = nil
            } catch {
                record(error)
                await reloadStatus()
            }
            do {
                let basis = read?.basis
                let current = try await repository.read(spaceID: engine.spaceID)
                if read?.basis == basis { try await accept(current) }
            } catch {
                bookReadFailed = true
                record(error)
            }
        } while syncAfterSave && status.enabled && !Task.isCancelled
    }

    func kit() async -> NativeSyncRecoveryKit? {
        guard !changingBook, let engine else { return nil }
        busy = true
        defer { busy = false }
        do { return try await engine.recoveryKit() } catch { record(error); return nil }
    }

    func refresh() async {
        await reloadStatus()
        await sync()
    }

    var cloudAvailable: Bool { engine != nil }
    var changingBook: Bool { busy || syncing }
    var reviewUnavailable: Bool { bookReadFailed || proposalReadFailed }

    var waitingProposals: Int {
        guard !reviewUnavailable else { return 0 }
        let open: Set<NativeHistoryImport.State> = [.submitted, .approved, .partlyAdded]
        return proposals.count { $0.state == .waiting } + imports.count { open.contains($0.state) }
    }

    private static var partLimit: Int? {
        #if DEBUG
            ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_PART_LIMIT"].flatMap { Int($0) }
        #else
            nil
        #endif
    }

    func refreshProposals() async {
        guard let root = store?.root, let space = read?.ledger.spaceID else {
            proposals = []
            imports = []
            return
        }
        let request = UUID()
        proposalRead = request
        do {
            let all = try await MacAgentFiles.proposals(root: root).all(at: Date())
            let history = try await MacAgentFiles.imports(root: root).summaries(book: space.rawValue)
            guard request == proposalRead, read?.ledger.spaceID == space else { return }
            proposals = all.filter { $0.book == space.rawValue }
            imports = history.filter { $0.state != .open }
            proposalReadFailed = false
        } catch {
            guard request == proposalRead, read?.ledger.spaceID == space else { return }
            proposals = []
            imports = []
            proposalReadFailed = true
        }
    }

    func approve(_ proposal: NativeAgentProposal) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let root = store?.root,
            proposal.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        busy = true
        defer { busy = false }
        let accepted = try await NativeAgentProposalReview.approve(
            proposal, store: MacAgentFiles.proposals(root: root), repository: repository, at: Date())
        try await accept(accepted.read)
        await refreshProposals()
        if status.enabled {
            syncAfterSave = true
            Task { await sync() }
        }
    }

    func reject(_ proposal: NativeAgentProposal) async throws {
        guard !changingBook, !reviewUnavailable, let root = store?.root, proposal.book == read?.ledger.spaceID.rawValue
        else {
            throw DomainValidationError.conflict
        }
        busy = true
        defer { busy = false }
        try await MacAgentFiles.proposals(root: root).reject(proposal, at: Date())
        await refreshProposals()
    }

    func approve(_ content: NativeHistoryContent, decision: NativeHistoryDecision) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let store, let space = read?.ledger.spaceID,
            content.header.book == space.rawValue
        else { throw DomainValidationError.conflict }
        var approved = decision
        approved.resolvedAt = Date()
        let imports = MacAgentFiles.imports(root: store.root)
        try await changingImport {
            try await imports.approve(
                content.header.id, decision: approved, repository: repository, device: store.deviceID)
            try await imports.add(content.header.id, repository: repository, limit: Self.partLimit)
        }
    }

    func add(_ content: NativeHistoryContent) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let root = store?.root,
            content.header.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        try await changingImport {
            try await MacAgentFiles.imports(root: root).add(content.header.id, repository: repository)
        }
    }

    func remove(_ content: NativeHistoryContent) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let store,
            content.header.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        try await changingImport {
            try await MacAgentFiles.imports(root: store.root).remove(
                content.header.id, repository: repository, device: store.deviceID, at: Date())
        }
    }

    private func changingImport(_ work: () async throws -> Void) async throws {
        busy = true
        defer { busy = false }
        do {
            try await work()
        } catch {
            await importChanged()
            throw error
        }
        await importChanged()
    }

    private func importChanged() async {
        guard let repository, let space = read?.ledger.spaceID else { return }
        do {
            try await accept(repository.read(spaceID: space))
        } catch {
            bookReadFailed = true
            record(error)
        }
        await refreshProposals()
        if status.enabled {
            syncAfterSave = true
            Task { await sync() }
        }
    }

    func reject(_ content: NativeHistoryContent) async throws {
        guard !changingBook, !reviewUnavailable, let root = store?.root,
            content.header.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        busy = true
        defer { busy = false }
        try await MacAgentFiles.imports(root: root).reject(content.header.id, at: Date())
        await refreshProposals()
    }
}
