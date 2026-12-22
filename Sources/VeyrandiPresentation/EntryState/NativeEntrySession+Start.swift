public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeEntrySession {
    public func startAtOnce(
        date: FinancialDate, locale: Locale, mode: NativeEntryMode, tripID: UUID? = nil,
        travel: ScopedReference<AccountUnit>? = nil
    ) {
        guard draftReadState == .notLoaded, !busy, draft == nil else { return }
        inputMode = mode
        var value = startValue(date: date, kind: .expense, locale: locale, followsDateMode: false)
        value.overviewTripID = tripID
        value.source = travel ?? value.source
        initialDraft = value
        draft = value
    }

    public func finishStart(
        date: FinancialDate, locale: Locale, followsDateMode: Bool, travel: ScopedReference<AccountUnit>? = nil
    ) async -> Bool {
        guard let first = initialDraft, draft?.id == first.id else { return true }
        await loadDrafts()
        retained.removeAll { $0.id == first.id }
        let ready = draftReadState == .ready
        let loaded = await loadDefaults()
        guard let value = draft, value.id == first.id, value.prepared == nil, !busy, !saved else { return true }
        guard ready, loaded else {
            guard isUntouched(since: first) else {
                if !ready { failure = .draftStorage }
                return true
            }
            await withdraw(value)
            return false
        }
        var full = startValue(date: date, kind: .expense, locale: locale, followsDateMode: followsDateMode)
        full.source = travel ?? full.source
        let keepsAmount =
            value.amountText.isEmpty || first.source == nil || currency(of: full.source) == currency(of: first.source)
        let takesSource =
            value.source == first.source && value.foreignCurrency == nil && value.kind != .transfer && keepsAmount
        let takesCategory = value.kind == .expense && value.category == first.category
        let takesDate = value.date == first.date
        let fill: (inout NativeEntryDraft) -> Void = {
            if takesSource { $0.source = full.source }
            if takesCategory { $0.category = full.category }
            if takesDate { $0.date = full.date }
        }
        if var initial = initialDraft {
            fill(&initial)
            initialDraft = initial
        }
        updateInput(fill)
        await flushInput()
        return true
    }

    private func withdraw(_ value: NativeEntryDraft) async {
        busy = true
        defer { busy = false }
        await flushInput()
        do { try await ledger.removeDraft(value) } catch { NativeFailureLog.record("untouched entry draft", error) }
        initialDraft = nil
        draft = nil
    }

    func startValue(
        date: FinancialDate, kind: NativeEntryKind, locale: Locale, followsDateMode: Bool
    ) -> NativeEntryDraft {
        var value = NativeEntryDraft(
            spaceID: ledger.spaceID, date: date, kind: kind, inputLocaleIdentifier: locale.identifier)
        let defaults = defaultsUnavailable ? nil : defaults
        guard let book = ledger.book else {
            defaultSelection = .unassigned
            return value
        }
        defaultSelection = defaults?.selection(in: book) ?? .unassigned
        if defaultSelection == .unassigned || kind == .transfer, let suggestedSource,
            suggestedSource.metadata.state.isActive, book.units.contains(suggestedSource),
            book.accounts.contains(where: { $0.id == suggestedSource.account.id && $0.metadata.state.isActive })
        {
            value.source = .init(spaceID: ledger.spaceID, id: suggestedSource.id)
        } else if case .available(let unit) = defaultSelection {
            value.source = .init(spaceID: ledger.spaceID, id: unit.id)
        } else if defaultSelection == .unassigned, let unit = NativeEntryStartAccount.unit(in: book) {
            value.source = .init(spaceID: ledger.spaceID, id: unit.id)
        }
        guard let defaults else { return value }
        if followsDateMode { value.date = defaults.startDate(today: date, book: book) }
        if kind != .transfer, let category = defaults.category(in: book),
            book.catalog.categories.first(where: { $0.id == category.id })?.applicability.permits(
                kind.purpose, direction: kind.isIncoming ? .incoming : .outgoing) == true
        {
            value.category = category
        }
        return value
    }

    private func isUntouched(since first: NativeEntryDraft) -> Bool {
        guard initialDraft != nil, let draft else { return false }
        var first = first
        first.amountCurrency = draft.amountCurrency
        return draft == first
    }

    private func currency(of source: ScopedReference<AccountUnit>?) -> Currency? {
        book?.units.first { $0.id == source?.id }?.currency
    }
}
