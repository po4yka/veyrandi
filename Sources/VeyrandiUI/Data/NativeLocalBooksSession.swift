import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Publishes accepted local selection. A review cannot grant financial execution rights.
@MainActor @Observable
public final class NativeLocalBooksSession {
    public private(set) var value: NativeLocalRegistryRead?
    public private(set) var review: NativeReviewedLocalBookSelection?
    public private(set) var creationReview: NativeReviewedLocalBookCreation?
    public private(set) var isBusy = false
    public private(set) var failed = false
    private let registry: any NativeLocalDataRegistry
    private let ledger: NativeLedgerSession?
    private let onSelected: @MainActor (NativeLocalRegistryRead) async -> Void

    public init(
        registry: any NativeLocalDataRegistry, ledger: NativeLedgerSession?,
        onSelected: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) {
        self.registry = registry; self.ledger = ledger; self.onSelected = onSelected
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
            let accepted = try await registry.select(review, at: Date())
            value = accepted.registry
            self.review = nil
            failed = false
            await onSelected(accepted.registry)
            return true
        } catch {
            // The original review and operation ID remain available for receipt-safe retry.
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

    public func acceptCreation() async -> Bool {
        guard !isBusy, let creationReview else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            let accepted = try await registry.create(creationReview, at: Date())
            value = accepted.registry
            self.creationReview = nil
            failed = false
            await onSelected(accepted.registry)
            return true
        } catch {
            failed = true
            return false
        }
    }

    public func pauseReview() { guard !isBusy else { return }; review = nil }

    /// Opens another space at once, from the space menu or the Settings list.
    public func open(spaceID: SpaceID) async -> Bool {
        guard value?.selectedSpaceID != spaceID else { return true }
        await prepare(spaceID: spaceID)
        guard review?.target.spaceID == spaceID else { return false }
        return await acceptSelection()
    }

    /// Creates a space next to the existing spaces and opens it. A failed save keeps the review for retry.
    public func create(name: String) async -> Bool {
        // A review that a failed save kept has its own name, and the person can change the name before the retry.
        // A save that did not land gets a new review. A save that landed without its answer made the space, so
        // the retry finishes that operation and then gives the space the new name: no second space appears.
        guard !isBusy else { return false }
        if let kept = creationReview, kept.book.name != name {
            isBusy = true
            // An unreadable receipt counts as landed: the retry of the same operation is the safe one.
            var landed = true
            do {
                if case .accepted = try await registry.creationReceipt(operationID: kept.operationID) {
                    landed = true
                } else {
                    landed = false
                }
            } catch {}
            isBusy = false
            if !landed { creationReview = nil }
        }
        if creationReview == nil { await prepareCreation(name: name) }
        guard let review = creationReview, await acceptCreation() else { return false }
        // The space exists and is open now. A rename that fails shows as a failure and must not lead to a second
        // space, so the creation is done either way.
        if review.book.name != name { _ = await rename(spaceID: review.book.spaceID, to: name) }
        return true
    }

    /// Renames a space other than Personal. The shell opens the renamed registry when the space is open.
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
