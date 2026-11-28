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
    public private(set) var inputMode: NativeEntryMode = .fullForm
    public private(set) var defaultSelection: NativeEntryDefaultSelection = .unassigned
    public private(set) var draft: NativeEntryDraft?
    public private(set) var retained: [NativeEntryDraft] = []
    public private(set) var saved = false
    public private(set) var saveWasBlocked = false
    public private(set) var busy = false
    public private(set) var failure: Failure?
    @ObservationIgnored private var pendingInput: NativeEntryDraft?
    @ObservationIgnored private var inputWriter: Task<Void, Never>?
    public let ledger: NativeLedgerSession
    private let attachments: (any NativeAttachmentStore)?
    public init(ledger: NativeLedgerSession, attachments: (any NativeAttachmentStore)? = nil) {
        self.ledger = ledger
        self.attachments = attachments
    }

    @discardableResult
    public func loadDefaults() async -> Bool {
        do {
            defaults = try await ledger.entryDefaultsStore.read()
            defaultsUnavailable = false
            return true
        } catch {
            defaultsUnavailable = true
            return false
        }
    }

    public func start(
        date: FinancialDate, kind: NativeEntryKind = .expense, locale: Locale = .current,
        mode: NativeEntryMode = .fullForm, followsDateMode: Bool = false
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
        if case .available(let unit) = defaultSelection { value.source = .init(spaceID: ledger.spaceID, id: unit.id) }
        if loaded, let book = ledger.book, let defaults {
            if followsDateMode { value.date = defaults.startDate(today: date, book: book) }
            if kind != .transfer, let category = defaults.category(in: book),
                book.catalog.categories.first(where: { $0.id == category.id })?.applicability.permits(
                    kind.purpose, direction: kind.isIncoming ? .incoming : .outgoing) == true
            {
                value.category = category
            }
        }
        draft = value; saved = false
        await persist(value)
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
        draft = value; saved = false
        await persist(value)
    }

    public func resume(_ value: NativeEntryDraft) async {
        guard !busy, value.spaceID == ledger.spaceID else { return }
        draft = value; saved = false; inputMode = .fullForm
        if let prepared = value.prepared {
            await ledger.load()
            if ledger.failure == nil, ledger.book?.journal.contains(where: { $0.command == prepared.command }) == true {
                saved = true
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
                    value, amounts: amounts, read: read, deviceID: ledger.deviceID, instant: Date())
                try await ledger.draftStore.save(value)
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
        let accepted = await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: Date())
        guard accepted else { failure = rejectedCommitFailure; return }
        saved = true
        failure = nil
        guard value.overviewTripID == nil, value.planPayment == nil else { return }
        do { try await ledger.draftStore.remove(id: value.id, spaceID: value.spaceID) } catch {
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
    public func reviewAgain() async {
        guard !busy, var value = draft, let prepared = value.prepared else { return }
        busy = true
        defer { busy = false }
        let result = await ledger.abandonReviewedCommand(
            operationID: prepared.command.identity.operationID,
            payloadDigest: prepared.command.identity.payloadDigest, expectedBasis: prepared.basis)
        switch result {
        case .saved: saved = true; failure = nil
        case .blocked: failure = .unresolved
        case .discarded:
            do {
                value = try value.startingFreshReview()
                try await ledger.draftStore.save(value)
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
        do { try await ledger.draftStore.save(value); draft = nil; return true } catch {
            failure = .draftStorage; return false
        }
    }

    public func discard() async -> Bool {
        guard !busy, let value = draft else { return true }
        busy = true
        defer { busy = false }
        await flushInput()
        if let prepared = value.prepared {
            let result = await ledger.abandonReviewedCommand(
                operationID: prepared.command.identity.operationID,
                payloadDigest: prepared.command.identity.payloadDigest, expectedBasis: prepared.basis)
            guard result != .blocked else { failure = .unresolved; return false }
            if result == .saved {
                saved = true
                if value.planPayment != nil { return false }
            }
        }
        do {
            try await ledger.draftStore.remove(id: value.id, spaceID: value.spaceID)
            draft = nil
            if !saved, value.original == nil { await removeAttachments(of: value.eventID) }
            return true
        } catch { failure = .draftStorage; return false }
    }

    private func removeAttachments(of event: EntityID<LedgerEvent>) async {
        guard let attachments else { return }
        let items: [NativeAttachment]
        do { items = try await attachments.attachments(for: .event(event)) } catch {
            failure = .draftStorage
            return
        }
        for item in items {
            do { try await attachments.remove(item.id) } catch { failure = .draftStorage }
        }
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
            retained = try await ledger.draftStore.read(spaceID: ledger.spaceID)
            draftReadState = .ready; failure = nil
        } catch {
            draftReadState = .failed; failure = .draftStorage
        }
    }

    private func persist(_ value: NativeEntryDraft) async {
        do { try await ledger.draftStore.save(value); failure = nil } catch { failure = .draftStorage }
    }

    private func writePendingInput() async {
        while let value = pendingInput {
            pendingInput = nil
            do {
                try await ledger.draftStore.save(value)
                if draft?.id == value.id { failure = nil }
            } catch {
                if draft?.id == value.id { failure = .draftStorage }
            }
        }
        inputWriter = nil
    }

    private func flushInput() async {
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
            try await ledger.draftStore.remove(id: value.id, spaceID: value.spaceID)
            value.overviewTripID = nil; value.planPayment = nil; draft = value; failure = nil; return true
        } catch { failure = .draftStorage; return false }
    }

}

extension NativeEntrySession {
    public var editConflict: LedgerEvent? {
        guard !saved, let original = draft?.original,
            let current = ledger.book?.events.first(where: { $0.id == original.id }), current != original
        else { return nil }
        return current
    }

    public func keepMine(amounts: NativeEntryAmounts?) async {
        guard !busy, let current = editConflict, current.metadata.state.isActive, current.isEditableInEntryForm else {
            return
        }
        if draft?.prepared != nil {
            await reviewAgain()
            guard !saved, draft?.prepared == nil else { return }
        }
        guard var value = draft else { return }
        value.original = current
        draft = value
        failure = nil
        await save(amounts: amounts)
    }

    public func beginEdit(_ event: LedgerEvent, locale: Locale) async {
        guard !busy, let book = ledger.book, draft == nil || saved else { return }
        do {
            var value = try NativeEntryDraft.editing(event, book: book, inputLocaleIdentifier: locale.identifier)
            func amountText(_ money: Money) -> String { LocalizedMoneyInput.text(money, locale: locale) }
            if let principal = event.components.first(where: { $0.purpose != .fee }) {
                value.amountText = amountText(principal.amount)
            }
            if value.kind == .transfer,
                let received = event.movements.first(where: {
                    $0.component.id == value.componentID && $0.amount.isPositive
                })
            {
                value.receivedText = amountText(received.amount)
            }
            if let fee = event.components.first(where: { $0.purpose == .fee }) {
                value.feeText = amountText(fee.amount)
            }
            value.rateText = value.rateText.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
            draft = value; saved = false; inputMode = .fullForm
            await persist(value)
        } catch { failure = .changedSource }
    }

}

extension NativeEntrySession {
    public func startTemplate(_ template: EntryTemplate, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved else { return }
        busy = true
        defer { busy = false }
        do {
            guard await loadDefaults(), let book = ledger.book else { return }
            let value = try NativeTemplateUse.draft(template, in: book, date: date, locale: locale, defaults: defaults)
            defaultSelection = defaults?.selection(in: book) ?? .unassigned
            inputMode = defaults?.mode == .amountFirst ? .amountFirst : .fullForm
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }
}

extension NativeEntrySession {
    public func duplicate(_ event: LedgerEvent, date: FinancialDate, locale: Locale) async {
        guard draftReadState == .ready, !busy, draft == nil || saved, let book = ledger.book else { return }
        busy = true
        defer { busy = false }
        do {
            let operation = try NativeEntryRecentOperation(event: event, book: book)
            let value = try repeatedDraft(operation, book: book, date: date, locale: locale)
            inputMode = .fullForm; defaultSelection = .unassigned
            draft = value; saved = false
            await persist(value)
        } catch { failure = .changedSource }
    }

    private func repeatedDraft(
        _ operation: NativeEntryRecentOperation, book: LedgerBook, date: FinancialDate, locale: Locale
    ) throws -> NativeEntryDraft {
        var value = try NativeEntryDraft.repeating(
            operation, book: book, date: date, inputLocaleIdentifier: locale.identifier)
        func amountText(_ money: Money) -> String { LocalizedMoneyInput.text(money, locale: locale) }
        value.amountText = amountText(operation.amount)
        value.receivedText = operation.received.map(amountText) ?? ""
        value.feeText = operation.fee.map(amountText) ?? ""
        value.rateText = value.rateText.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
        return value
    }
}
