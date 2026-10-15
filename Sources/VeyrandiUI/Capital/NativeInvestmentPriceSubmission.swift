public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Preserves the original price observation clock while dispatch uses its actual acceptance time.
@MainActor
public enum NativeInvestmentPriceSubmission {
    public static func submit(
        _ prepared: NativeInvestmentPricePrepared, ledger: NativeLedgerSession, at instant: Date
    ) async -> Bool {
        guard !ledger.isSaving, !ledger.isLoading, !Task.isCancelled else { return false }
        if ledger.financialRead?.ledger.journal.contains(where: { $0.command == prepared.command }) == true {
            return await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
        }
        if let original = ledger.pendingReviews.first(where: {
            $0.operationID == prepared.command.identity.operationID
        }) {
            guard matches(original, prepared: prepared, ledger: ledger) else { return false }
            return await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
        }
        guard
            let retained = await ledger.retainReviewedCommand(
                prepared.command, expectedBasis: prepared.expectedBasis, at: prepared.quote.basis.observedAt),
            matches(retained, prepared: prepared, ledger: ledger), !Task.isCancelled
        else { return false }
        return await ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
    }

    private static func matches(
        _ review: NativeReviewedLedgerCommand, prepared: NativeInvestmentPricePrepared, ledger: NativeLedgerSession
    ) -> Bool {
        guard let read = ledger.financialRead,
            review.command == prepared.command, review.basis == prepared.expectedBasis,
            review.preparedAt == prepared.quote.basis.observedAt
        else { return false }
        do { return try NativeInvestmentRetainedPreparation.price(review, read: read) == prepared } catch {
            return false
        }
    }
}
