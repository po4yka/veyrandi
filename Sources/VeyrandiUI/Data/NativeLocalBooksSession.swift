public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeLocalBooksSession {
    public private(set) var value: NativeLocalRegistryRead?
    public private(set) var review: NativeReviewedLocalBookSelection?
    public private(set) var creationReview: NativeReviewedLocalBookCreation?
    public private(set) var isBusy = false
    public private(set) var failed = false
    var transfers: (any NativeBookTransfers)? { registry as? any NativeBookTransfers }
    var transferDevice: UUID? { ledger?.deviceID }
    func refreshAfterTransfer() async { if let ledger { await ledger.load() } }
    private let registry: any NativeLocalDataRegistry
    private let ledger: NativeLedgerSession?
    private let onSelected: @MainActor (NativeLocalRegistryRead) async -> Void
    let now: @Sendable () -> Date

    public init(
        registry: any NativeLocalDataRegistry, ledger: NativeLedgerSession?, now: @escaping @Sendable () -> Date,
        onSelected: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) {
        self.registry = registry; self.ledger = ledger; self.now = now; self.onSelected = onSelected
    }

    public func load() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do { value = try await registry.read(); failed = false } catch { failed = true }
    }

    public func prepare(spaceID: SpaceID) async {
        guard let ledger, !isBusy, !ledger.isSaving, !ledger.isLoading, let source = ledger.financialRead else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            review = try await registry.prepareSelection(spaceID: spaceID, source: source.basis)
            failed = false
        } catch { failed = true }
    }

    public func acceptSelection() async -> Bool {
        guard let ledger, let review, !isBusy, !ledger.isSaving, !ledger.isLoading else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            let accepted = try await registry.select(review, at: now())
            value = accepted.registry
            self.review = nil
            failed = false
            await onSelected(accepted.registry)
            return true
        } catch {
            failed = true
            return false
        }
    }

    public func prepareCreation(name: String) async {
        guard !isBusy, creationReview == nil else { return }
        isBusy = true
        defer { isBusy = false }
        do { creationReview = try await registry.prepareCreation(name: name); failed = false } catch { failed = true }
    }

    public func acceptCreation() async -> Bool { await acceptCreation(name: nil) }

    private func acceptCreation(name: String?) async -> Bool {
        guard !isBusy, let creationReview else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            var accepted = try await registry.create(creationReview, at: now()).registry
            self.creationReview = nil
            failed = false
            if let name, name != creationReview.book.name {
                do {
                    accepted = try await registry.rename(
                        spaceID: creationReview.book.spaceID, to: name, from: accepted)
                } catch { failed = true }
            }
            value = accepted
            await onSelected(accepted)
            return true
        } catch {
            failed = true
            return false
        }
    }

    public func pauseReview() { guard !isBusy else { return }; review = nil }

    public func open(spaceID: SpaceID) async -> Bool {
        guard value?.selectedSpaceID != spaceID else { return true }
        await prepare(spaceID: spaceID)
        guard review?.target.spaceID == spaceID else { return false }
        return await acceptSelection()
    }

    public func create(name: String) async -> Bool {
        guard !isBusy else { return false }
        if let kept = creationReview, kept.book.name != name {
            isBusy = true
            let landed: Bool
            do {
                if case .accepted = try await registry.creationReceipt(operationID: kept.operationID) {
                    landed = true
                } else {
                    landed = false
                }
            } catch {
                NativeFailureLog.record("local book creation receipt", error)
                failed = true
                isBusy = false
                return false
            }
            isBusy = false
            if !landed { creationReview = nil }
        }
        if creationReview == nil { await prepareCreation(name: name) }
        guard creationReview != nil else { return false }
        return await acceptCreation(name: name)
    }

    public func rename(spaceID: SpaceID, to name: String) async -> Bool {
        guard !isBusy, let current = value else { return false }
        isBusy = true
        var renamed: NativeLocalRegistryRead?
        do {
            renamed = try await registry.rename(spaceID: spaceID, to: name, from: current)
            value = renamed; failed = false
        } catch { failed = true }
        isBusy = false
        guard let renamed else { return false }
        if renamed.selectedSpaceID == spaceID { await onSelected(renamed) }
        return true
    }
}
