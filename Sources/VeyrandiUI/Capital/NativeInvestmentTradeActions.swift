#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeInvestmentTradeForm {
        func advance() async {
            guard !busy, !ledger.isSaving, !ledger.isLoading else { return }
            busy = true; defer { busy = false }
            if pending == nil {
                guard let amounts = parsed, let read = ledger.financialRead, let selected = selectedLotQuantities else {
                    return
                }
                do {
                    var reviewedInput = input
                    reviewedInput.selectedLots = selected
                    pending = try NativeInvestmentTradePreparation.prepare(
                        reviewedInput, amounts: amounts, read: read, deviceID: ledger.deviceID,
                        at: NativeFinancialDay.instant(referenceDate))
                    failed = false; blocked = false; focused = nil
                } catch {
                    failed = true; blocked = error as? DomainValidationError == .investmentTradeBlocked
                }
            }
            guard let pending else { return }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        pending.command, expectedBasis: pending.expectedBasis, at: pending.review.event.dates.recordedAt
                    ) != nil
                failed = !retained
                return
            }
            saved = await ledger.commit(
                pending.command, expectedBasis: pending.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
            failed = !saved; unknown = !saved && ledger.failure == .unknownOutcome
        }
        func discard(close: Bool) async {
            guard !busy else { return }
            if let pending {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: pending.command.identity.operationID,
                    payloadDigest: pending.command.identity.payloadDigest, expectedBasis: pending.expectedBasis)
                switch outcome {
                case .saved: saved = true; return
                case .blocked: failed = true; unknown = true; return
                case .discarded: self.pending = nil; retained = false
                }
            }
            failed = false; unknown = false; blocked = false
            if close { dismiss(); return }
            guard
                let source = ledger.book?.capital.holdings.first(where: {
                    $0.position.id == input.source.position.id
                        && $0.position.metadata.spaceID == input.source.position.metadata.spaceID
                }),
                let cutoff = NativeFinancialDay.current(referenceDate)
            else { failed = true; return }
            let old = input
            input = .init(
                source: source, side: old.side, cutoff: cutoff, timeZoneIdentifier: TimeZone.current.identifier)
            input.unit = old.unit; input.date = old.date; input.selectedLots = old.selectedLots
        }
    }
#endif
