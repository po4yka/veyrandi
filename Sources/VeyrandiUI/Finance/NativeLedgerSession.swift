public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// Main-actor presentation of one durable book. A view never publishes an optimistic ledger.
@MainActor @Observable
public final class NativeLedgerSession {
    public enum Failure: Hashable, Sendable {
        case open, save, conflict, unknownOutcome
    }

    public let spaceID: SpaceID
    public let deviceID: UUID
    public let draftStore: any NativeEntryDraftStore
    public let entryDefaultsStore: any NativeEntryDefaultsStore
    public private(set) var financialRead: FinancialEngineRead?
    public var book: LedgerBook? { financialRead?.ledger }
    public private(set) var isLoading = false
    public private(set) var isSaving = false
    public private(set) var failure: Failure?
    private let repository: any LedgerRepository

    public init(
        repository: any LedgerRepository, draftStore: any NativeEntryDraftStore,
        entryDefaultsStore: any NativeEntryDefaultsStore, spaceID: SpaceID, deviceID: UUID
    ) {
        self.repository = repository
        self.draftStore = draftStore
        self.entryDefaultsStore = entryDefaultsStore
        self.spaceID = spaceID
        self.deviceID = deviceID
    }

    public func load() async {
        guard !isLoading, !isSaving else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let accepted = try await repository.read(spaceID: spaceID)
            try Task.checkCancellation()
            financialRead = accepted
            failure = nil
        } catch {
            if failure != .unknownOutcome { failure = .open }
        }
    }

    /// `command` is retained by the draft owner, including its identity, across any retry.
    public func commit(_ command: LedgerCommand, expectedGeneration: Revision, at instant: Date) async -> Bool {
        guard !isSaving, !isLoading else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            let accepted = try await repository.commit(command, expectedGeneration: expectedGeneration, at: instant)
            financialRead = accepted.read
            failure = nil
            return true
        } catch {
            // A failed acknowledgement is not proof of a failed save. Resolve the original receipt first.
            do {
                let accepted = try await repository.read(spaceID: spaceID)
                financialRead = accepted
                if accepted.ledger.journal.contains(where: { $0.command == command }) {
                    financialRead = accepted
                    failure = nil
                    return true
                }
                failure = (error as? DomainValidationError) == .conflict ? .conflict : .save
            } catch {
                failure = .unknownOutcome
            }
            return false
        }
    }
}
