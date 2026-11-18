public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeCaptureSession {
    /// Saves each checked card in order. A failure stops at that card; saved cards leave the review. A card that
    /// reached the acceptance boundary keeps its draft in Drafts, and a retry commits the same command again.
    /// Unchecked cards stay in the review for a decision.
    public func save(today: FinancialDate, locale: Locale) async {  // swiftlint:disable:this cyclomatic_complexity
        guard !busy, phase == .review else { return }
        guard let unit else { failure = .noAccount; return }
        saving = true
        defer { saving = false }
        failure = nil; imageNotKept = false; tripLinkPending = false
        for card in cards where selected.contains(card.id) {
            guard NativeCaptureReview.money(card, unit: unit) != nil, !needsDecision(card) else { continue }
            if card.planned {
                guard await savePlan(card, unit: unit) else { return }
                continue
            }
            guard let draft = await reviewedDraft(card, unit: unit, today: today, locale: locale),
                let prepared = draft.prepared
            else { return }
            if await !ledger.commit(prepared.command, expectedBasis: prepared.basis, at: Date()) {
                switch await release(prepared.command, basis: prepared.basis) {
                case .saved: break
                case .kept: failure = .save; return
                case .released:
                    // The draft stays in Drafts. Its next save needs a command on the current book.
                    await reviewAgain(draft, card: card, unit: unit, today: today, locale: locale)
                    failure = .save; return
                }
            }
            await keepImage(for: draft)
            // A record that waits for its trip link stays in Drafts, where opening it retries the link.
            if await finishTripLink(draft) {
                try? await ledger.draftStore.remove(id: draft.id, spaceID: draft.spaceID)
            }
            remove(card); savedCount += 1
        }
        if cards.isEmpty { phase = .saved }
    }

    /// Saves the planned payment of a card. A retry commits the same prepared command, so it saves one plan.
    private func savePlan(_ card: NativeCaptureCard, unit: AccountUnit) async -> Bool {
        let prepared: NativeOccurrencePrepared
        if let retained = plans[card.id] {
            prepared = retained
        } else {
            guard let read = ledger.financialRead,
                let input = try? NativeCaptureReview.plan(
                    card, unit: unit, timeZoneIdentifier: TimeZone.current.identifier),
                let made = try? NativeOccurrenceCommands.save(
                    input, read: read,
                    stamp: .init(operationID: UUID(), deviceID: ledger.deviceID, instant: Date()))
            else { failure = .unsaved; return false }
            plans[card.id] = made
            prepared = made
        }
        if await !ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: Date()) {
            switch await release(prepared.command, basis: prepared.expectedBasis) {
            case .saved: break
            case .kept: failure = .planSave; return false
            // The next save prepares the plan again, from the current book and the values that the card shows.
            case .released: plans[card.id] = nil; failure = .planSave; return false
            }
        }
        plans[card.id] = nil
        remove(card); savedCount += 1; savedPlanCount += 1
        return true
    }

    /// The retained reviewed draft of a card, or a new one stored before the acceptance boundary, as the form does.
    private func reviewedDraft(
        _ card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) async -> NativeEntryDraft? {
        if let retained = reviewed[card.id] { return retained }
        guard let read = ledger.financialRead else { failure = .unsaved; return nil }
        do {
            var (draft, amounts) = try NativeCaptureReview.draft(card, unit: unit, today: today, locale: locale)
            draft.overviewTripID = tripID
            draft.prepared = try NativeEntryPreparation.prepare(
                draft, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: Date())
            try await ledger.draftStore.save(draft)
            reviewed[card.id] = draft
            return draft
        } catch {
            failure = .unsaved; return nil
        }
    }

    private enum Refusal { case saved, released, kept }

    /// After a refused save nothing is saved, and the refused command can never run on a changed book: its kept
    /// review is removed. Only an unknown outcome keeps the command, for the exact retry.
    private func release(_ command: LedgerCommand, basis: CalculationReadBasis) async -> Refusal {
        guard ledger.failure != .unknownOutcome else { return .kept }
        let operationID = command.identity.operationID
        guard ledger.pendingReviews.contains(where: { $0.operationID == operationID }) else { return .released }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: operationID, payloadDigest: command.identity.payloadDigest, expectedBasis: basis)
        switch outcome {
        case .saved: return .saved
        case .discarded: return .released
        case .blocked: return .kept
        }
    }

    /// Prepares the same draft again on the current book, as Review again does in the form.
    private func reviewAgain(
        _ draft: NativeEntryDraft, card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) async {
        guard let read = ledger.financialRead else { return }
        do {
            var fresh = try draft.startingFreshReview()
            let amounts = try NativeCaptureReview.draft(card, unit: unit, today: today, locale: locale).1
            fresh.prepared = try NativeEntryPreparation.prepare(
                fresh, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: Date())
            try await ledger.draftStore.save(fresh)
            reviewed[card.id] = fresh
        } catch {
            // The earlier draft stays in Drafts, where the form can review it again.
        }
    }

    private func keepImage(for draft: NativeEntryDraft) async {
        guard keepsImage, let image, let attachments else { return }
        guard let jpeg = await NativeAttachmentImage.photo(image, crop: imageCrop),
            (try? await attachments.add(
                jpeg, contentType: NativeAttachmentContent.jpeg, to: .event(draft.eventID), at: Date()))
                != nil
        else {
            imageNotKept = true
            return
        }
    }

    private func finishTripLink(_ draft: NativeEntryDraft) async -> Bool {
        guard draft.overviewTripID != nil else { return true }
        guard let linkTrip, let read = ledger.financialRead, await linkTrip(draft, read) else {
            tripLinkPending = true
            return false
        }
        return true
    }
}
