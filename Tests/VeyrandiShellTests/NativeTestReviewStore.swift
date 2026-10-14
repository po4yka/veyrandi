import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Injected persistence failure for session rules. Real SwiftData review durability is tested separately.
actor NativeTestReviewStore: NativeLedgerCommandReviewStore {
    private var records: [UUID: NativeReviewedLedgerCommand] = [:]
    private var failsRetention = false
    func failRetention() { failsRetention = true }
    func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] {
        records.values.filter { $0.basis.spaceID == spaceID }
    }
    func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? {
        records[operationID].flatMap { $0.basis.spaceID == spaceID ? $0 : nil }
    }
    func retain(_ review: NativeReviewedLedgerCommand) async throws {
        if failsRetention { throw DomainValidationError.invalidState("injected retention failure") }
        if let prior = records[review.operationID], prior != review { throw DomainValidationError.conflict }
        records[review.operationID] = review
    }
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
        guard review.hasAcceptedReceipt(in: accepted) else { throw DomainValidationError.conflict }
        records.removeValue(forKey: review.operationID)
    }
    func discardForUITest(_ review: NativeReviewedLedgerCommand, current: FinancialEngineRead) async throws {
        guard records[review.operationID] == review, !review.hasAcceptedReceipt(in: current) else {
            throw DomainValidationError.conflict
        }
        records.removeValue(forKey: review.operationID)
    }
}
