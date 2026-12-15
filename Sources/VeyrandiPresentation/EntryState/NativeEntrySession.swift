public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeEntrySession {
    public enum Failure: Hashable, Sendable {
        case draftStorage, invalidInput, unresolved, changedSource
        case storageFull
        case notSaved
    }
    public enum DraftReadState: Hashable, Sendable { case notLoaded, ready, failed }
    public private(set) var draftReadState: DraftReadState = .notLoaded
    public private(set) var defaults: NativeEntryDefaults?
    public private(set) var defaultsUnavailable = false
    public package(set) var inputMode: NativeEntryMode = .fullForm
    public package(set) var defaultSelection: NativeEntryDefaultSelection = .unassigned
    private var initialDraft: NativeEntryDraft?
    public package(set) var draft: NativeEntryDraft?
    public private(set) var retained: [NativeEntryDraft] = []
    public package(set) var saved = false
    public private(set) var saveWasBlocked = false
    public package(set) var busy = false
    public package(set) var failure: Failure?
    @ObservationIgnored private var pendingInput: NativeEntryDraft?
    @ObservationIgnored private var inputWriter: Task<Void, Never>?
    public let ledger: NativeLedgerSession
    private let attachments: (any NativeAttachmentStore)?
    public var book: LedgerBook? { ledger.book }
    public var spaceID: SpaceID { ledger.spaceID }
    package var lifeTimeRefunds: NativeLifeTimeRefunds { ledger.lifeTimeRefunds }
    public init(ledger: NativeLedgerSession, attachments: (any NativeAttachmentStore)? = nil) {
        self.ledger = ledger
        self.attachments = attachments
    }

    package func instant(_ reference: Date?) -> Date { ledger.instant(reference) }

    @discardableResult
    public func loadDefaults() async -> Bool {
        do {
            defaults = try await ledger.entryDefaults()
            defaultsUnavailable = false
            return true
        } catch {
            defaultsUnavailable = true
            return false
        }
    }

    public func start(
        date: FinancialDate, kind: NativeEntryKind = .expense, locale: Locale = .current,
        mode: NativeEntryMode = .fullForm, followsDateMode: Bool = false,
        suggestedSource: AccountUnit? = nil
    ) async {
        guard draftReadState == .ready, !busy, draft == nil || saved else { return }
        busy = true
        defer { busy = false }
        let loaded = await loadDefaults()
        var value = NativeEntryDraft(
            spaceID: ledger.spaceID, date: date, kind: kind, inputLocaleIdentifier: locale.identifier)
        inputMode = mode
        if loaded, let book = ledger.book, let defaults {
            defaultSelection = defaults.selection(in: book)
        } else {
            defaultSelection = .unassigned
        }
        if case .available(let unit) = defaultSelection {
            value.source = .init(spaceID: ledger.spaceID, id: unit.id)
        } else if defaultSelection == .unassigned, let suggestedSource, suggestedSource.metadata.state.isActive,
            ledger.book?.units.contains(suggestedSource) == true,
            ledger.book?.accounts.contains(where: {
                $0.id == suggestedSource.account.id && $0.metadata.state.isActive
            }) == true
        {
            value.source = .init(spaceID: ledger.spaceID, id: suggestedSource.id)
        }
        if loaded, let book = ledger.book, let defaults {
            if followsDateMode { value.date = defaults.startDate(today: date, book: book) }
            if kind != .transfer, let category = defaults.category(in: book),
                book.catalog.categories.first(where: { $0.id == category.id })?.applicability.permits(
                    kind.purpose, direction: kind.isIncoming ? .incoming : .outgoing) == true
            {
                value.category = category
            }
        }
        await beginCleanDraft(value)
    }

    public func repeatRecent(_ operation: NativeEntryRecentOperation, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved, let book = ledger.book else { return }
        busy = true
        defer { busy = false }
        do {
            var value = try repeatedDraft(operation, book: book, date: date, locale: locale)
            inputMode = .fullForm
            defaultSelection = .unassigned
            if await loadDefaults(), let defaults {
                defaultSelection = defaults.selection(in: book)
                switch defaultSelection {
                case .available(let unit):
                    value.source =
                        unit.currency == operation.source.currency && unit.id != value.destination?.id
                        ? .init(spaceID: book.spaceID, id: unit.id) : nil
                case .unavailable: value.source = nil
                case .unassigned: break
                }
            }
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }

    public func adopt(_ value: NativeEntryDraft) async {
        guard draftReadState == .ready, !busy, draft == nil || saved, value.spaceID == ledger.spaceID,
            value.prepared == nil
        else { return }
        busy = true
        defer { busy = false }
        inputMode = .fullForm; defaultSelection = .unassigned
        var value = value
        if let book { value.checkDestination(in: book) }
        draft = value; saved = false
        await persist(value)
    }

    public func resume(_ value: NativeEntryDraft) async {
        guard !busy, value.spaceID == ledger.spaceID else { return }
        initialDraft = nil
        var value = value
        if let book { value.checkDestination(in: book) }
        draft = value; saved = false; inputMode = .fullForm
        if let prepared = value.prepared {
            await ledger.load()
            if ledger.failure == nil, let read = ledger.financialRead {
                saved = read.hasAcceptedReceipt(for: prepared.command, from: prepared.basis)
            }
        }
    }

    public func resumeSavedDraft(id: UUID) async -> Bool {
        await loadDrafts()
        guard let value = retained.first(where: { $0.id == id }) else { return false }
        await resume(value)
        return true
    }

    public func updateInput(confirmingRules: Bool = false, _ edit: (inout NativeEntryDraft) -> Void) {
        guard !busy, !saved, var value = draft, value.prepared == nil else { return }
        let oldKind = value.kind, oldSource = value.source, oldPayee = value.counterparty, oldRate = value.rateText
        if value.amountCurrency == nil {
            value.amountCurrency = ledger.book?.units.first { $0.id == value.source?.id }?.currency
        }
        edit(&value)
        if oldSource != value.source, let book = ledger.book {
            do { value = try value.selectingSource(value.source, in: book) } catch { failure = .changedSource; return }
            let currencies = [oldSource, value.source].map { old in book.units.first { $0.id == old?.id }?.currency }
            if value.foreignCurrency != nil, currencies[0] == currencies[1] { value.rateText = oldRate }
        }
        if let book { value.checkDestination(in: book) }
        if oldKind != value.kind, let book = ledger.book {
            do { value = try value.selectingKind(value.kind, in: book) } catch { failure = .changedSource; return }
        }
        if !confirmingRules && (oldKind != value.kind || oldSource != value.source || oldPayee != value.counterparty) {
            value.ruleChoiceConfirmed = false
        }
        draft = value
        pendingInput = value
        if inputWriter == nil { inputWriter = Task { await writePendingInput() } }
    }

    public func change(_ edit: (inout NativeEntryDraft) -> Void) async {
        updateInput(edit)
        await flushInput()
    }

    public func save(amounts: NativeEntryAmounts?) async {
        guard !busy, !saved, var value = draft, ledger.financialRead != nil else { return }
        busy = true
        saveWasBlocked = false
        defer {
            busy = false
            saveWasBlocked = !saved && failure != nil
        }
        await flushInput()
        guard let read = ledger.financialRead else { failure = .changedSource; return }
        do {
            if value.prepared == nil {
                guard let amounts else { failure = .invalidInput; return }
                value.prepared = try NativeEntryPreparation.prepare(
                    value, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: ledger.instant(nil))
                try await ledger.saveDraft(value)
                draft = value
            }
            guard let prepared = value.prepared else { return }
            await commit(prepared, of: value)
        } catch {
            failure =
                NativeStorageFull.matches(error)
                ? .storageFull : error is DomainValidationError ? .invalidInput : .draftStorage
        }
    }

    private func commit(_ prepared: NativeEntryPrepared, of value: NativeEntryDraft) async {
        let accepted = await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: ledger.instant(nil))
        guard accepted else { failure = rejectedCommitFailure; return }
        saved = true
        failure = nil
        guard value.overviewTripID == nil, value.planPayment == nil else { return }
        do { try await ledger.removeDraft(value) } catch {
            failure = .draftStorage
        }
    }

    private var rejectedCommitFailure: Failure {
        if ledger.storageFull { return .storageFull }
        switch ledger.failure {
        case .unknownOutcome: return .unresolved
        case .conflict: return .changedSource
        default: return .notSaved
        }
    }
}

extension NativeEntrySession {
    package var receipt: NativeEntryReceipt? {
        guard saved, let draft, let book else { return nil }
        do { return try NativeEntryReceipt(draft, in: book) } catch {
            NativeFailureLog.record("entry receipt", error)
            return nil
        }
    }

    private func settle(_ prepared: NativeEntryPrepared) async -> NativeLedgerSession.ReviewAbandonment {
        let identity = prepared.command.identity
        return await ledger.abandonReviewedCommand(
            operationID: identity.operationID, payloadDigest: identity.payloadDigest,
            expectedBasis: prepared.basis, lostReview: true)
    }

    public func reviewAgain() async {
        guard !busy, var value = draft, let prepared = value.prepared else { return }
        busy = true
        defer { busy = false }
        let result = await settle(prepared)
        switch result {
        case .saved: saved = true; failure = nil
        case .blocked: failure = .unresolved
        case .discarded:
            do {
                value = try value.startingFreshReview()
                if let book { value.checkDestination(in: book) }
                try await ledger.saveDraft(value)
                draft = value; failure = nil
            } catch { failure = .draftStorage }
        }
    }

}

extension NativeEntrySession {
    public func pause() async -> Bool {
        guard !busy, let value = draft else { return true }
        busy = true
        defer { busy = false }
        await flushInput()
        do { try await ledger.saveDraft(value); draft = nil; return true } catch {
            failure = .draftStorage; return false
        }
    }

    package func beginCleanDraft(_ value: NativeEntryDraft) async {
        initialDraft = value
        draft = value; saved = false
        await persist(value)
    }

    package func attachmentsWillChange() { initialDraft = nil }

    public func canCloseWithoutConfirmation() async -> Bool {
        guard !busy, !saved, let value = draft, var initial = initialDraft else { return false }
        if initial.amountCurrency == nil { initial.amountCurrency = value.amountCurrency }
        guard value == initial else { return false }
        guard value.original == nil, let attachments else { return true }
        let items = await attachments.attachmentsIfReadable(for: .event(value.eventID))
        return items?.isEmpty == true && draft == value && initialDraft != nil && !busy && !saved
    }

    public func discard() async -> Bool {
        guard !busy, let value = draft else { return true }
        busy = true
        defer { busy = false }
        await flushInput()
        if let prepared = value.prepared {
            let result = await settle(prepared)
            guard result != .blocked else { failure = .unresolved; return false }
            if result == .saved {
                saved = true
                if value.planPayment != nil { return false }
            }
        }
        do {
            try await ledger.removeDraft(value)
            draft = nil
            if !saved, value.original == nil { await removeAttachments(of: value.eventID) }
            return true
        } catch { failure = .draftStorage; return false }
    }

    private func removeAttachments(of event: EntityID<LedgerEvent>) async {
        guard let attachments, let items = await attachments.attachmentsIfReadable(for: .event(event)) else { return }
        for item in items { await attachments.removeOrKeepOrphan(item.id) }
    }
}

extension NativeEntrySession {
    public func deleteRetained(_ value: NativeEntryDraft) async -> Bool {
        guard draft == nil || saved else { return false }
        let prior = (draft: draft, saved: saved, mode: inputMode)
        await resume(value)
        guard draft?.id == value.id else { return false }
        let removed = await discard()
        if !removed { draft = prior.draft; saved = prior.saved; inputMode = prior.mode }
        await loadDrafts()
        return removed
    }

    public func loadDrafts() async {
        draftReadState = .notLoaded
        do {
            retained = try await ledger.entryDrafts()
            draftReadState = .ready; failure = nil
        } catch {
            draftReadState = .failed; failure = .draftStorage
        }
    }

    package func persist(_ value: NativeEntryDraft) async {
        do { try await ledger.saveDraft(value); failure = nil } catch { failure = .draftStorage }
    }

    private func writePendingInput() async {
        while let value = pendingInput {
            pendingInput = nil
            do {
                try await ledger.saveDraft(value)
                if draft?.id == value.id { failure = nil }
            } catch {
                if draft?.id == value.id { failure = .draftStorage }
            }
        }
        inputWriter = nil
    }

    public func flushInput() async {
        while let writer = inputWriter { await writer.value }
    }
}

extension NativeEntrySession {
    public func finishOverviewLink(accepted: NativeOverviewState) async -> Bool {
        guard !busy, saved, let value = draft else { return false }
        guard let tripID = value.overviewTripID else { return true }
        guard let read = ledger.financialRead, accepted.scope.accepts(read),
            accepted.trips.contains(where: { $0.id == tripID && $0.linkedEventIDs.contains(value.eventID.rawValue) })
        else { return false }
        return await abandonOverviewLink()
    }

    public func abandonOverviewLink() async -> Bool {
        guard !busy, saved, var value = draft else { return false }
        busy = true
        defer { busy = false }
        do {
            try await ledger.removeDraft(value)
            value.overviewTripID = nil; value.planPayment = nil; draft = value; failure = nil; return true
        } catch { failure = .draftStorage; return false }
    }

}
