#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeShoppingCheckoutSheet {
        func record() async {
            guard let prepared, !busy else { return }
            busy = true
            defer { busy = false }
            error = nil
            let current = session.book?.shoppingLists.first { $0.id == list.id }?.pendingCheckout
            if current?.id != prepared.checkout.id {
                let begun = await session.update { try $0.beginCheckout(prepared.checkout, listID: list.id) }
                guard begun else {
                    error = "Could not save"
                    return
                }
            }
            if !retained {
                retained =
                    await ledger.retainReviewedCommand(
                        prepared.command, expectedBasis: prepared.basis, at: prepared.checkout.createdAt) != nil
                guard retained else { return failed() }
            }
            guard await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: ledger.now()) else {
                return failed()
            }
            unknown = false
            _ = await session.update { try $0.completeCheckout(listID: list.id) }
            saved = true
        }

        private func failed() {
            unknown = ledger.failure == .unknownOutcome
            switch ledger.failure {
            case .unknownOutcome: error = "Save status is unknown"
            case .conflict: error = "Review changed"
            default: error = "Changes were not saved"
            }
        }

        func reviewAgain() async {
            guard let prepared, !busy else { return }
            busy = true
            defer { busy = false }
            if retained {
                let outcome = await ledger.abandonReviewedCommand(
                    operationID: prepared.command.identity.operationID,
                    payloadDigest: prepared.command.identity.payloadDigest, expectedBasis: prepared.basis)
                switch outcome {
                case .saved:
                    _ = await session.update { try $0.completeCheckout(listID: list.id) }
                    saved = true
                    return
                case .blocked:
                    unknown = true
                    error = "Save status is unknown"
                    return
                case .discarded:
                    retained = false
                }
            }
            if session.book?.shoppingLists.first(where: { $0.id == list.id })?.pendingCheckout != nil {
                guard await session.update({ try $0.discardPendingCheckout(listID: list.id) }) else {
                    error = "Could not save"
                    return
                }
            }
            error = nil
            unknown = false
            self.prepared = nil
        }
    }
#endif
