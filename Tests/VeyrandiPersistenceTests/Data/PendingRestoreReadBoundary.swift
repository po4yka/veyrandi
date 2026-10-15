import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Controlled read instability only; financial and personal capture stores remain actual persisted adapters.
actor PendingRestoreReadBoundary: NativeLocalRestoreRecoveryStore {
    private let first: [NativeProtectedLocalRestore]
    private let second: [NativeProtectedLocalRestore]?
    private let failsClosing: Bool
    private var reads = 0
    init(first: [NativeProtectedLocalRestore], second: [NativeProtectedLocalRestore]?, failsClosing: Bool = false) {
        self.first = first; self.second = second; self.failsClosing = failsClosing
    }
    func pendingRestores() throws -> [NativeProtectedLocalRestore] {
        reads += 1
        if reads > 1, failsClosing { throw PendingRestoreReadFailure.interrupted }
        return reads > 1 ? (second ?? first) : first
    }
    func pendingRestore(operationID: UUID) throws -> NativeProtectedLocalRestore? {
        throw PendingRestoreReadFailure.unexpectedCommand
    }
    func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) throws -> NativeLocalRestorePreparationLookup { throw PendingRestoreReadFailure.unexpectedCommand }
    func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) throws {
        throw PendingRestoreReadFailure.unexpectedCommand
    }
    func executeRetained(
        _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) throws -> NativeLocalRestoreAcceptance {
        throw PendingRestoreReadFailure.unexpectedCommand
    }
    func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) throws -> NativeLocalRestoreLookup? {
        throw PendingRestoreReadFailure.unexpectedCommand
    }
    func restoreResults() throws -> [NativeLocalRestoreLookup] { throw PendingRestoreReadFailure.unexpectedCommand }
}
enum PendingRestoreReadFailure: Error, Equatable { case interrupted, unexpectedCommand }
