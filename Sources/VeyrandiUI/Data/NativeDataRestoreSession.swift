public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeDataRestoreServices: Sendable {
    let registry: any NativeLocalDataRegistry
    let store: any NativeLocalRestoreRecoveryStore
    let preparation: NativeDataRestorePreparation
    let recovery: NativeLocalRestoreRecovery
    let source: @Sendable (SpaceID) async throws -> FinancialEngineRead
    public init(
        registry: any NativeLocalDataRegistry, store: any NativeLocalRestoreRecoveryStore,
        preparation: NativeDataRestorePreparation, recovery: NativeLocalRestoreRecovery,
        source: @escaping @Sendable (SpaceID) async throws -> FinancialEngineRead
    ) {
        self.registry = registry; self.store = store; self.preparation = preparation
        self.recovery = recovery; self.source = source
    }
}

@MainActor @Observable
public final class NativeDataRestoreSession {
    public private(set) var review: NativeReviewedLocalRestore?
    public private(set) var intent: NativeProtectedLocalRestore?
    public private(set) var pending: [NativeProtectedLocalRestore] = []
    public private(set) var results: [NativeLocalRestoreLookup] = []
    public private(set) var accepted: NativeLocalRestoreAcceptance?
    public private(set) var isBusy = false
    private var preparation: Task<Void, Never>?
    public private(set) var failed = false { didSet { codeFailed = false } }
    public private(set) var codeFailed = false
    public private(set) var unknown = false
    public var selectedBookFailed = false
    public var replacing: (spaceID: SpaceID, recoveryName: String)?
    private var candidate: NativeRestoreCandidate?
    private var pendingOpening: NativeReviewedLocalBookSelection?
    private let services: NativeDataRestoreServices
    private let now: @Sendable () -> Date
    private let mayDisclose: @MainActor () -> Bool
    private let onAccepted: @MainActor (NativeLocalRegistryRead) async -> Void
    public init(
        services: NativeDataRestoreServices, now: @escaping @Sendable () -> Date,
        mayDisclose: @escaping @MainActor () -> Bool,
        onAccepted: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) {
        self.services = services; self.now = now; self.mayDisclose = mayDisclose; self.onAccepted = onAccepted
    }
    public var canDisclose: Bool { mayDisclose() }
    var isPreparing: Bool { preparation != nil }
    func startPreparation(_ work: @escaping @MainActor () async -> Void) {
        preparation = Task {
            defer { preparation = nil }
            await work()
        }
    }
    func cancelPreparation() { preparation?.cancel() }
    public var hasOriginalPreparation: Bool { candidate != nil }
    public func load() async {
        guard !isBusy, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let pending = try await services.store.pendingRestores()
            let results = try await services.store.restoreResults()
            guard mayDisclose() else { throw CancellationError() }
            self.pending = pending; self.results = results; failed = false
        } catch { failed = true }
    }
    public func prepare(atURL url: URL, recoveryText: String, name: String) async {
        guard !isBusy, review == nil, accepted == nil, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let code = try NativeBackupRecoveryCode(displayText: recoveryText)
            if candidate == nil { candidate = try await prepareCandidate(url: url, name: name, code: code) }
            guard let candidate, mayDisclose() else { throw CancellationError() }
            try await prepareOriginal(candidate, code: code)
        } catch { fail(error) }
    }
    public func canResume(operationID: UUID) -> Bool {
        !isBusy && review == nil && accepted == nil && mayDisclose()
            && (candidate == nil || candidate?.review.operationID == operationID)
    }
    public func resume(operationID: UUID, recoveryText: String) async {
        guard canResume(operationID: operationID) else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let recovery = services.recovery, code = try NativeBackupRecoveryCode(displayText: recoveryText)
            let task = Task { @concurrent in try await recovery.recover(operationID: operationID, recoveryCode: code) }
            let recovered = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            if let candidate {
                guard recovered.review == candidate.review,
                    recovered.intent.identity.sourceArtifactID == candidate.opened.artifactID,
                    recovered.intent.backupCiphertext == candidate.opened.ciphertext
                else { throw DomainValidationError.conflict }
            }
            try await requireOriginalAccess(recovered.review)
            guard mayDisclose() else { throw CancellationError() }
            review = recovered.review; intent = recovered.intent; candidate = nil; failed = false; unknown = false
        } catch { fail(error) }
    }
    private func fail(_ error: any Error) {
        failed = !Task.isCancelled
        switch error {
        case NativeBackupProtectionError.invalidRecoveryCode, NativeBackupProtectionError.failedAuthentication:
            codeFailed = true
        default: break
        }
    }
    public func accept() async -> Bool {
        guard !isBusy, accepted == nil, let review, let intent, mayDisclose() else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            try await requireOriginalAccess(review)
            try await requireUnopenedBook(review)
            guard mayDisclose() else { throw CancellationError() }
            let value = try await services.recovery.execute(review: review, intent: intent, at: now())
            guard mayDisclose() else { unknown = true; failed = true; return false }
            accepted = value; unknown = false; failed = false
            return true
        } catch {
            failed = true; if !(error is DomainValidationError) { unknown = true }
            return false
        }
    }
    public func openAccepted() async {
        guard let accepted, !isBusy, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let current = try await services.registry.read()
            guard let destination = accepted.receipt.destinations.first?.book,
                current.books.contains(destination), mayDisclose()
            else { throw DomainValidationError.conflict }
            var selected = try await selectedRegistry(accepted: accepted, current: current, destination: destination)
            guard selected.selectedSpaceID == destination.spaceID, selected.books.contains(destination),
                try await services.registry.read() == selected, mayDisclose()
            else { throw DomainValidationError.conflict }
            var renameFailed = false
            if let replacing, replacing.spaceID != destination.spaceID {
                do {
                    selected = try await services.registry.rename(
                        spaceID: replacing.spaceID, to: replacing.recoveryName, from: selected)
                    self.replacing = nil
                } catch { renameFailed = true }
            }
            self.accepted = .init(receipt: accepted.receipt, registry: selected)
            pendingOpening = nil
            await onAccepted(selected)
            failed = renameFailed
        } catch { failed = true }
    }
    public func checkOriginalResult() async {
        guard !isBusy, let review, mayDisclose() else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await services.registry.lookup(operationID: review.operationID)
            let current = try await services.registry.read()
            guard mayDisclose() else { throw CancellationError() }
            if case .accepted(let receipt) = result {
                accepted = .init(receipt: receipt, registry: current); unknown = false; failed = false
            } else {
                results = try await services.store.restoreResults()
                failed = true
            }
        } catch { failed = true }
    }
    public func discard() async -> Bool {
        guard !isBusy, let original = review ?? candidate?.review, mayDisclose() else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            try await requireOriginalAccess(original)
            let current = try await services.registry.read()
            guard mayDisclose() else { throw CancellationError() }
            let outcome = try await services.store.abandonRestore(original, expected: current.basis)
            guard mayDisclose() else { throw CancellationError() }
            if case .accepted(let receipt) = outcome {
                accepted = .init(receipt: receipt, registry: current); unknown = false; failed = false
                return false
            }
            self.review = nil; intent = nil; candidate = nil; failed = false; unknown = false
            pending.removeAll { $0.identity.operationID == original.operationID }
            return true
        } catch { failed = true; return false }
    }

}

extension NativeDataRestoreSession {
    private func selectedRegistry(
        accepted: NativeLocalRestoreAcceptance, current: NativeLocalRegistryRead, destination: NativeLocalBook
    ) async throws -> NativeLocalRegistryRead {
        if let opening = pendingOpening {
            try requireOpeningRetry(opening, current: current, destination: destination)
            return try await services.registry.select(opening, at: now()).registry
        }
        guard current == accepted.registry else { throw DomainValidationError.conflict }
        guard current.selectedSpaceID != destination.spaceID else { return current }
        guard let sourceID = current.selectedSpaceID else { throw DomainValidationError.scopeMismatch }
        let source = try await services.source(sourceID)
        let selection = try await services.registry.prepareSelection(
            spaceID: destination.spaceID, source: source.basis)
        guard selection.registry == current, selection.target.spaceID == destination.spaceID,
            selection.target.storeID == destination.storeID, mayDisclose()
        else { throw DomainValidationError.conflict }
        pendingOpening = selection
        return try await services.registry.select(selection, at: now()).registry
    }

    private func requireOpeningRetry(
        _ opening: NativeReviewedLocalBookSelection, current: NativeLocalRegistryRead, destination: NativeLocalBook
    ) throws {
        guard opening.target.spaceID == destination.spaceID, opening.target.storeID == destination.storeID else {
            throw DomainValidationError.conflict
        }
        if current == opening.registry { return }
        guard current.selectedSpaceID == destination.spaceID, current.books == opening.registry.books,
            current.basis.storeID == opening.registry.basis.storeID,
            current.basis.principal == opening.registry.basis.principal,
            current.basis.revision == (try opening.registry.basis.revision.advanced())
        else { throw DomainValidationError.conflict }
    }

    private func prepareOriginal(_ original: NativeRestoreCandidate, code: NativeBackupRecoveryCode) async throws {
        let recovery = services.recovery
        let authentication = Task { @concurrent in
            try recovery.authenticate(opened: original.opened, review: original.review, recoveryCode: code)
        }
        try await withTaskCancellationHandler {
            try await authentication.value
        } onCancel: {
            authentication.cancel()
        }
        try await requireOriginalAccess(original.review)
        let current = try await services.registry.read()
        guard mayDisclose() else { throw CancellationError() }
        let lookup = try await services.store.inspectRestorePreparation(original.review, expected: current.basis)
        guard mayDisclose() else { throw CancellationError() }
        switch lookup {
        case .accepted(let receipt):
            accepted = .init(receipt: receipt, registry: current)
            candidate = nil; failed = false; unknown = false
        case .absent, .pending:
            let task = Task { @concurrent in
                switch lookup {
                case .pending(let intent):
                    let recovered = try recovery.recover(intent: intent, recoveryCode: code)
                    guard recovered.review == original.review,
                        intent.identity.sourceArtifactID == original.opened.artifactID,
                        intent.backupCiphertext == original.opened.ciphertext
                    else { throw DomainValidationError.conflict }
                    return intent
                case .absent:
                    return try await recovery.retain(
                        opened: original.opened, review: original.review, recoveryCode: code)
                default: throw DomainValidationError.conflict
                }
            }
            let retained = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
            try await requireOriginalAccess(original.review)
            guard mayDisclose() else { throw CancellationError() }
            intent = retained; review = original.review; candidate = nil; failed = false; unknown = false
        case .cancelled, .deleted: throw DomainValidationError.conflict
        }
    }

    private func prepareCandidate(
        url: URL, name: String, code: NativeBackupRecoveryCode
    ) async throws -> NativeRestoreCandidate {
        let registry = try await services.registry.read()
        let authority: NativeLocalRestoreAuthority
        if let selected = registry.selectedSpaceID {
            authority = try await selectedAuthority(selected, registry: registry)
        } else {
            authority = .emptyRegistry(registry.basis)
        }
        guard mayDisclose() else { throw CancellationError() }
        let preparation = services.preparation
        let task = Task { @concurrent in try preparation.open(atURL: url, recoveryCode: code) }
        let opened = try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
        guard mayDisclose() else { throw CancellationError() }
        let names = opened.archive.books.indices.map { index in
            opened.archive.books.count == 1 ? name : "\(name) \(index + 1)"
        }
        return try .init(
            opened: opened,
            review: .prepare(archive: opened.archive, registry: registry, authority: authority, names: names))
    }
    private func selectedAuthority(
        _ selected: SpaceID, registry: NativeLocalRegistryRead
    ) async throws -> NativeLocalRestoreAuthority {
        do {
            return .selectedBook(try await services.source(selected).basis)
        } catch {
            try Task.checkCancellation()
            guard selectedBookFailed else { throw error }
            return .unopenedBook(registry.basis)
        }
    }
    private func requireUnopenedBook(_ review: NativeReviewedLocalRestore) async throws {
        guard case .unopenedBook = review.authority, let selected = review.registry.selectedSpaceID else { return }
        guard selectedBookFailed,
            try await selectedAuthority(selected, registry: review.registry) == review.authority
        else {
            throw DomainValidationError.conflict
        }
    }
    private func requireOriginalAccess(_ review: NativeReviewedLocalRestore) async throws {
        let current = try await services.registry.read()
        guard current.basis.storeID == review.registry.basis.storeID,
            current.basis.principal == review.registry.basis.principal
        else { throw DomainValidationError.conflict }
        if case .selectedBook(let expected) = review.authority {
            let source = try await services.source(expected.spaceID)
            guard source.basis.spaceID == expected.spaceID, source.basis.storeID == expected.storeID,
                source.basis.principal == expected.principal, source.basis.accessRevision == expected.accessRevision
            else { throw DomainValidationError.conflict }
        }
        guard mayDisclose() else { throw CancellationError() }
    }
}

private struct NativeRestoreCandidate: Sendable {
    let opened: NativeOpenedDataRestore
    let review: NativeReviewedLocalRestore
}
