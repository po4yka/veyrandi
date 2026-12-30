public import Foundation
import VeyrandiApplication
public import VeyrandiCore
import VeyrandiPresentation

public struct NativeCaptureSavedRecord: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let name: String
    public let amount: Money
}

extension NativeCaptureSession {
    public var savedRecordCount: Int { savedCount - savedPlanCount }
    public func firstSavedRecords(_ limit: Int) -> [NativeCaptureSavedRecord] { Array(savedRecords.prefix(limit)) }
    public func clearFailure() { failure = nil }
    func fail(_ reason: NativeCaptureFailure) { failure = .capture(reason) }

    public func save(today: FinancialDate, locale: Locale) async {
        guard !busy, phase == .review else { return }
        guard let unit else { failure = .noAccount; return }
        saving = true
        defer { saving = false }
        failure = nil; imageNotKept = false; tripLinkPending = false
        for card in cards where selected.contains(card.id) {
            guard NativeCaptureReview.money(card, unit: unit) != nil, !needsDecision(card) else { continue }
            guard await saveCard(card, unit: unit, today: today, locale: locale) else { return }
        }
    }

    private func saveCard(
        _ card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) async -> Bool {
        if card.planned { return await savePlan(card, unit: unit) }
        guard let draft = await reviewedDraft(card, unit: unit, today: today, locale: locale),
            let prepared = draft.prepared
        else { return false }
        if await !ledger.commit(prepared.command, expectedBasis: prepared.basis, at: ledger.instant(nil)) {
            switch await release(prepared.command, basis: prepared.basis) {
            case .saved: break
            case .kept: failure = .save; return false
            case .released:
                await reviewAgain(draft, card: card, unit: unit, today: today, locale: locale)
                failure = .save; return false
            }
        }
        await keepImage(for: draft)
        if await finishTripLink(draft) {
            await removeSavedDraft(draft)
        }
        if let amount = NativeCaptureReview.money(card, unit: unit) {
            savedRecords.append(.init(id: card.id, name: card.item.name, amount: amount))
        }
        savedCount += 1; remove(card)
        return true
    }

    private func removeSavedDraft(_ draft: NativeEntryDraft) async {
        do {
            try await ledger.removeDraft(draft)
        } catch {
            NativeFailureLog.record("capture draft cleanup", error)
        }
    }

    private func savePlan(_ card: NativeCaptureCard, unit: AccountUnit) async -> Bool {
        let prepared: NativeOccurrencePrepared
        if let retained = plans[card.id] {
            prepared = retained
        } else {
            guard let read = ledger.financialRead else { failure = .unsaved; return false }
            do {
                let input = try NativeCaptureReview.plan(
                    card, unit: unit, timeZoneIdentifier: TimeZone.current.identifier)
                let made = try NativeOccurrenceCommands.save(
                    input, read: read,
                    stamp: .init(operationID: UUID(), deviceID: ledger.deviceID, instant: ledger.instant(nil)))
                plans[card.id] = made
                prepared = made
            } catch {
                failure = .unsaved; return false
            }
        }
        if await !ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: ledger.instant(nil)) {
            switch await release(prepared.command, basis: prepared.expectedBasis) {
            case .saved: break
            case .kept: failure = .planSave; return false
            case .released: plans[card.id] = nil; failure = .planSave; return false
            }
        }
        plans[card.id] = nil
        savedCount += 1; savedPlanCount += 1; remove(card)
        return true
    }

    private func reviewedDraft(
        _ card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) async -> NativeEntryDraft? {
        if let retained = reviewed[card.id] { return retained }
        guard let read = ledger.financialRead else { failure = .unsaved; return nil }
        do {
            var (draft, amounts) = try NativeCaptureReview.draft(card, unit: unit, today: today, locale: locale)
            draft.overviewTripID = tripID
            draft.prepared = try NativeEntryPreparation.prepare(
                draft, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: ledger.instant(nil))
            try await ledger.saveDraft(draft)
            reviewed[card.id] = draft
            return draft
        } catch {
            failure = .unsaved; return nil
        }
    }

    private enum Refusal { case saved, released, kept }

    private func release(_ command: LedgerCommand, basis: CalculationReadBasis) async -> Refusal {
        guard ledger.failure != .unknownOutcome else { return .kept }
        let operationID = command.identity.operationID
        guard ledger.pendingReview(for: operationID) != nil else { return .released }
        let outcome = await ledger.abandonReviewedCommand(
            operationID: operationID, payloadDigest: command.identity.payloadDigest, expectedBasis: basis)
        switch outcome {
        case .saved: return .saved
        case .discarded: return .released
        case .blocked: return .kept
        }
    }

    private func reviewAgain(
        _ draft: NativeEntryDraft, card: NativeCaptureCard, unit: AccountUnit, today: FinancialDate, locale: Locale
    ) async {
        guard let read = ledger.financialRead else { return }
        do {
            var fresh = try draft.startingFreshReview()
            let amounts = try NativeCaptureReview.draft(card, unit: unit, today: today, locale: locale).1
            fresh.prepared = try NativeEntryPreparation.prepare(
                fresh, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: ledger.instant(nil))
            try await ledger.saveDraft(fresh)
            reviewed[card.id] = fresh
        } catch {
            NativeFailureLog.record("capture review again", error)
            reviewed[card.id] = nil
        }
    }

    private func keepImage(for draft: NativeEntryDraft) async {
        guard keepsImage, let image, let attachments else { return }
        guard let jpeg = await NativeAttachmentImage.photo(image, crop: imageCrop) else {
            imageNotKept = true
            return
        }
        do {
            _ = try await attachments.add(
                jpeg, contentType: NativeAttachmentContent.jpeg, to: .event(draft.eventID), at: ledger.instant(nil))
        } catch {
            imageNotKept = true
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
