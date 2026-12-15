import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacShoppingReview: Identifiable {
    let id = UUID()
    let list: NativeShoppingList
    let life: MacLife
    let read: FinancialEngineRead
    let checkout: NativeShoppingCheckout
    let command: LedgerCommand
}

extension MacLedger {
    func recordShopping(_ review: MacShoppingReview) async -> Bool {
        guard let session, read?.basis == review.read.basis,
            await updateLife(
                review.life,
                change: {
                    try $0.beginCheckout(review.checkout, listID: review.list.id)
                }), self.session === session, canSave, let life, life.scope == review.life.scope,
            life.book.shoppingLists.first(where: { $0.id == review.list.id })?.pendingCheckout == review.checkout
        else { return false }
        var saved = false
        await changeRecords {
            guard
                await session.retainReviewedCommand(
                    review.command, expectedBasis: review.read.basis, at: review.checkout.createdAt) != nil
            else { return false }
            saved = await session.commit(review.command, expectedBasis: review.read.basis, at: Date())
            return saved
        }
        guard saved, self.session === session else { return false }
        return await updateLife(life) { try $0.completeCheckout(listID: review.list.id) }
    }

    func resolveShopping(_ list: NativeShoppingList, in source: MacLife, cancel: Bool) async -> Bool {
        guard canSave, let pending = list.pendingCheckout, let session, source.scope == life?.scope,
            source.book.revision == life?.book.revision
        else { return false }
        var recorded: Bool?
        await changeRecords {
            await session.load()
            guard self.session === session, let book = session.book,
                session.failure == nil, !session.reviewStorageUnavailable
            else { return false }
            if NativeShoppingCheckoutFlow.resolution(of: pending, in: book) == .recorded {
                recorded = true
                return false
            }
            guard let review = session.pendingReviews.first(where: { $0.operationID == pending.operationID }) else {
                if cancel { recorded = false }
                return false
            }
            if cancel {
                recorded = await cancelShopping(review, session: session)
                return false
            }
            if await session.commit(review.command, expectedBasis: review.basis, at: Date()) {
                recorded = true
                return true
            }
            return false
        }
        guard let recorded, self.session === session else { return false }
        return await updateLife(source) { book in
            if recorded {
                try book.completeCheckout(listID: list.id)
            } else {
                try book.discardPendingCheckout(listID: list.id)
            }
        }
    }

    private func cancelShopping(_ review: NativeReviewedLedgerCommand, session: NativeLedgerSession) async -> Bool? {
        let result = await session.abandonReviewedCommand(
            operationID: review.operationID, payloadDigest: review.command.identity.payloadDigest,
            expectedBasis: review.basis)
        switch result {
        case .saved: return true
        case .discarded: return false
        case .blocked: return nil
        }
    }

    func reverseShopping(_ list: NativeShoppingList, in source: MacLife, read: FinancialEngineRead, reason: String)
        async -> Bool
    {
        guard let text = DomainText.label(reason, maximumLength: 200), let checkout = list.recordedCheckout,
            self.read?.basis == read.basis, source.scope == life?.scope, source.book.revision == life?.book.revision
        else { return false }
        if read.ledger.events.first(where: { $0.id == checkout.eventID })?.metadata.state.isActive == true {
            guard
                await apply(
                    in: read,
                    prepare: { device, now in
                        guard
                            let command = NativeRecordActions.trashEventsIfAvailable(
                                [.init(spaceID: source.scope.spaceID, id: checkout.eventID)], book: read.ledger,
                                deviceID: device, operationID: UUID(), at: now)
                        else { throw DomainValidationError.conflict }
                        return command
                    })
            else { return false }
        }
        return await updateLife(source) { book in
            try book.reverseCheckout(checkout.id, listID: list.id, reason: text, at: Date())
        }
    }
}
