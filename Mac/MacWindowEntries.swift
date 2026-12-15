import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
final class MacWindowEntries {
    private var session: NativeLedgerSession?
    private var editors: [UUID: NativeEntrySession] = [:]
    private var claims: [UUID: UUID] = [:]

    enum Intent {
        case new(NativeEntryKind, AccountUnit?)
        case resume(NativeEntryDraft)
        case edit(LedgerEvent)
        case duplicate(LedgerEvent)
        case template(EntryTemplate)
        case recent(NativeEntryRecentOperation)
    }
    private(set) var retained: [NativeEntryDraft] = []
    private(set) var unavailable = false

    func install(_ session: NativeLedgerSession) async {
        let previous = editors
        self.session = session
        editors = [:]
        retained = []
        claims = [:]
        for entry in previous.values { await entry.flushInput() }
        await refresh()
    }

    func refresh() async {
        guard let session else { return }
        do {
            let drafts = try await session.entryDrafts()
            guard self.session === session else { return }
            let reserved = Set(editors.values.compactMap { $0.draft?.id })
            retained = drafts.filter { draft in
                guard !reserved.contains(draft.id), !claims.values.contains(draft.id) else { return false }
                guard draft.planPayment == nil, let prepared = draft.prepared else { return true }
                return session.financialRead?.hasAcceptedReceipt(for: prepared.command, from: prepared.basis) != true
            }
            unavailable = false
        } catch {
            if self.session === session { unavailable = true }
        }
    }

    subscript(window: UUID) -> NativeEntrySession? { editors[window] }

    func begin(_ intent: Intent, in window: UUID, locale: Locale) async {
        guard let session, editors[window] == nil else { return }
        let source: AccountUnit?
        if case .new(_, let unit) = intent { source = unit } else { source = nil }
        let entry = NativeEntrySession(ledger: session, suggestedSource: source)
        if case .resume(let draft) = intent {
            guard retained.contains(draft), !claims.values.contains(draft.id) else { return }
            claims[window] = draft.id
            retained.removeAll { $0.id == draft.id }
        }
        editors[window] = entry
        defer { if editors[window] === entry { claims[window] = nil } }
        await entry.loadDrafts()
        guard editors[window] === entry, entry.draftReadState == .ready else {
            if editors[window] === entry { editors[window] = nil; claims[window] = nil; unavailable = true }
            return
        }
        await start(intent, entry: entry, window: window, locale: locale)
        if editors[window] === entry, entry.draft == nil || (entry.saved && entry.draft?.planPayment == nil) {
            claims[window] = nil
            editors[window] = nil
            unavailable = !entry.saved
        }
    }

    private func start(_ intent: Intent, entry: NativeEntrySession, window: UUID, locale: Locale) async {
        let session = entry.ledger
        guard let day = MacFinancialDateText.localDay(session.now()) else { return }
        switch intent {
        case .resume(let draft):
            guard let current = entry.retained.first(where: { $0.id == draft.id }) else {
                claims[window] = nil; editors[window] = nil
                await refresh()
                return
            }
            await entry.resume(current)
        case .edit(let edit):
            await entry.beginEdit(edit, locale: locale)
        case .duplicate(let duplicate):
            await entry.duplicate(duplicate, date: day, locale: locale)
        case .recent(let operation):
            await entry.repeatRecent(operation, date: day, locale: locale)
        case .template(let template):
            await entry.startTemplate(template, date: day, locale: locale)
        case .new(let kind, _):
            await entry.start(
                date: day, kind: kind, locale: locale, followsDateMode: true)
        }
    }

    private var starting = Set<NativeEntryPlanPayment>()

    func beginPayment(_ request: MacStagePayment, locale: Locale) async {
        let payment = request.payment
        guard let session, let book = session.book, starting.insert(payment).inserted else { return }
        defer { starting.remove(payment) }
        await refresh()
        guard self.session === session, !unavailable,
            !editors.values.contains(where: { $0.draft?.planPayment == payment })
        else { return }
        if let draft = retained.first(where: { $0.planPayment == payment }) {
            await begin(.resume(draft), in: request.id, locale: locale)
            return
        }
        let money = request.unpaid.left
        guard let unit = Self.activeUnits(in: book).first(where: { $0.currency == money.currency }) else { return }
        await begin(.new(.expense, unit), in: request.id, locale: locale)
        guard self.session === session, let entry = editors[request.id] else { return }
        entry.updateInput { draft in
            if !book.units.contains(where: { $0.id == draft.source?.id && $0.currency == money.currency }) {
                draft.source = .init(spaceID: book.spaceID, id: unit.id)
            }
            draft.amountCurrency = money.currency
            draft.amountText = LocalizedMoneyInput.text(money, locale: locale)
            draft.note = request.plan.name
            draft.category = nil
            if !payment.refundable, let id = request.plan.category,
                book.catalog.categories.contains(where: { $0.id == id && $0.metadata.state.isActive })
            {
                draft.category = .init(spaceID: book.spaceID, id: id)
            }
            draft.planPayment = payment
        }
    }

    func close(_ window: UUID) async {
        guard let entry = editors[window] else { return }
        await entry.flushInput()
        guard editors[window] === entry else { return }
        claims[window] = nil
        editors[window] = nil
        await refresh()
    }

    func removeResolved(_ operation: UUID, saved: Bool) async {
        guard let session, let draft = retained.first(where: { $0.operationID == operation }) else { return }
        do {
            if !saved || draft.planPayment == nil { try await session.removeDraft(draft) }
            await refresh()
        } catch { unavailable = true }
    }
}
