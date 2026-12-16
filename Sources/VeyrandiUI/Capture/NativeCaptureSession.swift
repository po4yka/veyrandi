public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore
public import VeyrandiPresentation

@MainActor @Observable
public final class NativeCaptureSession {
    public enum Phase: Hashable, Sendable { case input, reading, analyzing, review, saved }
    public enum Failure: Hashable, Sendable {
        case capture(NativeCaptureFailure), save, unsaved, noAccount
        case planSave
        case documentTooLong
    }

    public let source: NativeCaptureSource
    public let ledger: NativeLedgerSession
    let services: NativeCaptureServices
    public var text = ""
    public var route: NativeCaptureRouteKind = .onDevice
    public var unitID: EntityID<AccountUnit>?
    public var selected: Set<UUID> = []
    public internal(set) var phase: Phase = .input
    public internal(set) var failure: Failure?
    public private(set) var cards: [NativeCaptureCard] = []
    public private(set) var notUnderstood: [String] = []
    var unreadPages: [String] = []
    public internal(set) var savedCount = 0
    public internal(set) var savedPlanCount = 0
    public internal(set) var savedRecords: [NativeCaptureSavedRecord] = []
    public private(set) var envelope: NativeCaptureEnvelope?
    public internal(set) var documentName: String?
    public internal(set) var pageCount = 0
    public internal(set) var image: Data?
    public internal(set) var saving = false
    public internal(set) var reviewed: [UUID: NativeEntryDraft] = [:]
    var plans: [UUID: NativeOccurrencePrepared] = [:]
    public func isLocked(_ card: NativeCaptureCard) -> Bool { reviewed[card.id] != nil || plans[card.id] != nil }
    public var hasRetainedCommand: Bool { !reviewed.isEmpty || !plans.isEmpty }
    public var book: LedgerBook? { ledger.book }
    public var spaceID: SpaceID { ledger.spaceID }
    private var inputLength: Int { text.trimmingCharacters(in: .whitespacesAndNewlines).count }
    public var canAnalyzeText: Bool { !busy && (1...NativeCaptureInput.textLimit).contains(inputLength) }

    public func enter(_ value: String) {
        text = value
        if inputLength > NativeCaptureInput.textLimit {
            failure = .capture(.tooLong)
        } else if failure == .capture(.tooLong) {
            failure = nil
        }
    }
    public func isSelected(_ id: UUID) -> Bool { selected.contains(id) }
    public func select(_ id: UUID, _ value: Bool) {
        if value { selected.insert(id) } else { selected.remove(id) }
    }
    fileprivate var duplicates: [UUID: NativeCaptureDuplicate] = [:]
    fileprivate var keptDuplicates: Set<UUID> = []
    @ObservationIgnored private var pendingInput: NativeCaptureInput?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    public var keepsImage = false
    public internal(set) var imageNotKept = false
    @ObservationIgnored var imageCrop = NativeCaptureCrop.full
    public internal(set) var tripLinkPending = false
    public private(set) var usage: NativeAIUsage?
    public private(set) var tokenCount: NativeCaptureTokenCount?
    @ObservationIgnored private var countTask: Task<Void, Never>?
    let attachments: (any NativeAttachmentStore)?
    let tripID: UUID?
    let linkTrip: ((NativeEntryDraft, FinancialEngineRead) async -> Bool)?

    public init(
        source: NativeCaptureSource, ledger: NativeLedgerSession, services: NativeCaptureServices,
        attachments: (any NativeAttachmentStore)? = nil, tripID: UUID? = nil,
        linkTrip: ((NativeEntryDraft, FinancialEngineRead) async -> Bool)? = nil
    ) {
        self.source = source; self.ledger = ledger; self.services = services
        self.attachments = attachments; self.tripID = tripID; self.linkTrip = linkTrip
    }

    public var canKeepImage: Bool { image != nil && attachments != nil }

    public var unit: AccountUnit? { units.first { $0.id == unitID } }

    public var units: [AccountUnit] {
        guard let book = ledger.book else { return [] }
        return book.units.filter { unit in
            unit.metadata.state.isActive
                && book.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive }
        }
    }

    public private(set) var cloud: NativeCaptureCloudRoute?
    @ObservationIgnored private var resolvedCloud = false
    public var busy: Bool { phase == .reading || phase == .analyzing || saving || ledger.isSaving }
    public var selectedReadyCount: Int {
        cards.filter {
            selected.contains($0.id) && !needsDecision($0) && NativeCaptureReview.money($0, unit: unit) != nil
        }.count
    }

    public func loadDefaults() async {
        if !resolvedCloud {
            resolvedCloud = true
            cloud = await services.cloud?.current()
            if cloud?.isDefault == true, phase == .input, envelope == nil { route = .cloud }
        }
        if ledger.book == nil { await ledger.load() }
        guard unit == nil else { return }
        do {
            let defaults = try await ledger.entryDefaults()
            guard unit == nil, let book = ledger.book else { return }
            if case .available(let account) = defaults.selection(in: book) {
                unitID = account.id
            } else if units.count == 1 {
                unitID = units.first?.id
            }
        } catch {
            failure = .noAccount
        }
    }

    public func analyze(today: FinancialDate, locale: Locale) {
        failure = nil
        let input: NativeCaptureInput
        do {
            input = try NativeCaptureInput(
                source: source, text: text, today: today, localeIdentifier: locale.identifier,
                categoryNames: ledger.book.map { book in
                    NativeCaptureReview.categories(for: .expense, in: book).map(\.name)
                } ?? [], documentName: documentName, pageCount: pageCount)
        } catch {
            let reason = error as? NativeCaptureFailure ?? .failed
            let typed = source == .text || source == .voice
            failure = reason == .tooLong && !typed ? .documentTooLong : .capture(reason)
            phase = .input; return
        }
        if route == .cloud, let cloud {
            if cloud.reviewsBeforeSending {
                pendingInput = input
                resetTokenCount()
                envelope = NativeCaptureEnvelope(input: input, recipient: cloud.recipient)
                phase = .input
                return
            }
            run(cloud.extractor, input, reviewed: cloud)
        } else {
            run(services.onDevice, input)
        }
    }

    public func send(_ review: NativeCaptureEnvelope?) {
        guard let review, review == envelope, let cloud else { return }
        let input = review.input
        envelope = nil; pendingInput = nil; resetTokenCount()
        run(cloud.extractor, input, reviewed: cloud)
    }

    public func keepOnDevice(run now: Bool) {
        guard envelope != nil else { return }
        let input = pendingInput
        envelope = nil; pendingInput = nil; route = .onDevice; resetTokenCount()
        if now, let input { run(services.onDevice, input) }
    }

    private func run(
        _ extractor: any NativeCaptureExtractor, _ input: NativeCaptureInput, reviewed: NativeCaptureCloudRoute? = nil
    ) {
        start(.analyzing) { [ledger] in
            if let reviewed, try await !self.checkRoute(reviewed, input: input) { return }
            let result: NativeCaptureResult
            do {
                result = try await extractor.extract(input)
            } catch NativeCaptureFailure.cloudCredentialChanged {
                try await self.reviewChangedRoute(input, current: self.services.cloud?.current())
                return
            }
            try Task.checkCancellation()
            await self.loadDefaults()
            try Task.checkCancellation()
            guard let book = ledger.book else { throw NativeCaptureFailure.failed }
            self.cards = NativeCaptureReview.cards(result, book: book)
            self.notUnderstood = result.notUnderstood
            self.usage = result.usage
            self.keptDuplicates = []
            self.refreshDuplicates()
            self.selected = NativeCaptureReview.initialSelection(self.cards, unit: self.unit)
                .subtracting(self.duplicates.keys)
            self.reviewed = [:]
            self.phase = .review
        }
    }

}

extension NativeCaptureSession {
    func start(_ phase: Phase, _ work: @escaping @MainActor () async throws -> Void) {
        task?.cancel()
        generation += 1
        let current = generation
        let previous = self.phase == .review ? Phase.review : Phase.input
        self.phase = phase; failure = nil
        task = Task {
            do {
                try await work()
            } catch {
                guard current == self.generation else { return }
                let reason = error as? NativeCaptureFailure
                if !(error is CancellationError), reason != .cancelled { self.failure = .capture(reason ?? .failed) }
                self.phase = previous
            }
        }
    }

    public func cancel() {
        task?.cancel(); task = nil; generation += 1
        if phase == .reading || phase == .analyzing { phase = .input }
    }

    public func editInput() {
        cancel(); phase = .input; cards = []; notUnderstood = []; selected = []; reviewed = [:]; plans = [:]
        duplicates = [:]; keptDuplicates = []; imageNotKept = false; tripLinkPending = false
    }

    public func remove(_ card: NativeCaptureCard) {
        cards.removeAll { $0.id == card.id }; selected.remove(card.id); reviewed[card.id] = nil
        plans[card.id] = nil
        refreshDuplicates()
        finishIfResolved()
    }

    public func ignore(_ passage: String) {
        if let index = notUnderstood.firstIndex(of: passage) { notUnderstood.remove(at: index) }
        finishIfResolved()
    }

    private func finishIfResolved() {
        if savedCount > 0, cards.isEmpty, notUnderstood.isEmpty { phase = .saved }
    }

    public func setCategory(_ category: VeyrandiCore.Category?, for card: NativeCaptureCard) {
        guard !isLocked(card), let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[index].category = category.map { .init(spaceID: ledger.spaceID, id: $0.id) }
        cards[index].categoryName = category?.name
    }

    public func selectUnit(_ id: EntityID<AccountUnit>?) {
        guard !busy, !hasRetainedCommand, id != unitID else { return }
        let firstChoice = unit == nil
        unitID = id
        if unit != nil, failure == .noAccount { failure = nil }
        keptDuplicates.removeAll()
        refreshDuplicates()
        if firstChoice {
            selected = NativeCaptureReview.initialSelection(cards, unit: unit).subtracting(duplicates.keys)
            return
        }
        let ready = Set(
            cards.filter { NativeCaptureReview.money($0, unit: unit) != nil && !needsDecision($0) }.map(\.id))
        selected = selected.intersection(ready)
    }

    public func formDraft(for card: NativeCaptureCard, today: FinancialDate, locale: Locale) -> NativeEntryDraft {
        NativeCaptureReview.formDraft(card, spaceID: ledger.spaceID, unit: unit, today: today, locale: locale)
    }
}

extension NativeCaptureSession {
    public func duplicate(of card: NativeCaptureCard) -> NativeCaptureDuplicate? {
        keptDuplicates.contains(card.id) ? nil : duplicates[card.id]
    }

    public func needsDecision(_ card: NativeCaptureCard) -> Bool {
        duplicate(of: card) != nil || card.item.issues.contains(.invoice)
    }

    public func revise(
        _ card: NativeCaptureCard, name: String, kind: NativeCaptureItemKind, amount: Money, date: FinancialDate
    ) {
        guard phase == .review, !busy, !isLocked(card), amount.currency == unit?.currency, amount.isPositive,
            amount.hasEntryPrecision, !card.planned || kind == .expense,
            let index = cards.firstIndex(of: card)
        else { return }
        var changed = card
        if changed.item.kind != kind { changed.category = nil; changed.categoryName = nil }
        changed.item.kind = kind
        changed.item.name = name
        changed.item.amount = amount.amount
        changed.item.currencyCode = amount.currency.code
        changed.item.date = date
        changed.item.issues.removeAll { $0 != .invoice && $0 != .repeats }
        cards[index] = changed
        keptDuplicates.removeAll()
        refreshDuplicates()
        selected.subtract(duplicates.keys)
        if !needsDecision(changed), NativeCaptureReview.money(changed, unit: unit) != nil {
            selected.insert(changed.id)
        }
    }

    public func keepBoth(_ card: NativeCaptureCard) {
        keptDuplicates.insert(card.id)
        if !needsDecision(card), NativeCaptureReview.money(card, unit: unit) != nil { selected.insert(card.id) }
    }

    public func recordInvoice(_ card: NativeCaptureCard, today: FinancialDate) {
        answer(card) { NativeCaptureReview.recorded($0, today: today) }
    }

    public func planCard(_ card: NativeCaptureCard, today: FinancialDate) {
        guard NativeCaptureReview.canPlan(card) else { return }
        answer(card) { NativeCaptureReview.planned($0, today: today) }
    }

    private func answer(_ card: NativeCaptureCard, _ change: (NativeCaptureCard) -> NativeCaptureCard) {
        guard !isLocked(card),
            let index = cards.firstIndex(where: { $0.id == card.id })
        else { return }
        cards[index] = change(cards[index])
        refreshDuplicates()
        if !needsDecision(cards[index]), NativeCaptureReview.money(cards[index], unit: unit) != nil {
            selected.insert(card.id)
        }
    }

    fileprivate func refreshDuplicates() {
        guard let book = ledger.book else { duplicates = [:]; return }
        duplicates = NativeCaptureReview.duplicates(cards, unit: unit, book: book)
    }
}
public enum NativeCaptureTokenCount: Hashable, Sendable { case counting, counted(Int), failed }

extension NativeCaptureSession {
    private func checkRoute(_ reviewed: NativeCaptureCloudRoute, input: NativeCaptureInput) async throws -> Bool {
        let current = await services.cloud?.current()
        try Task.checkCancellation()
        guard current?.recipient == reviewed.recipient, current?.isDefault == reviewed.isDefault,
            current?.reviewsBeforeSending == reviewed.reviewsBeforeSending
        else {
            try reviewChangedRoute(input, current: current)
            return false
        }
        return true
    }

    private func reviewChangedRoute(_ input: NativeCaptureInput, current: NativeCaptureCloudRoute?) throws {
        try Task.checkCancellation()
        resetTokenCount()
        cloud = current
        pendingInput = current == nil ? nil : input
        envelope = current.map { NativeCaptureEnvelope(input: input, recipient: $0.recipient) }
        failure = .capture(.cloudCredentialChanged)
        phase = .input
        if current == nil { route = .onDevice; resolvedCloud = false }
    }

    public var canCountTokens: Bool { envelope != nil && cloud?.countTokens != nil }

    public func countTokens(_ review: NativeCaptureEnvelope?) {
        guard let review, review == envelope, let cloud, let count = cloud.countTokens else { return }
        let input = review.input
        countTask?.cancel()
        tokenCount = .counting
        countTask = Task {
            do {
                guard try await self.checkRoute(cloud, input: input) else { return }
                let value = try await count(input)
                try Task.checkCancellation()
                self.tokenCount = value.map { .counted($0) } ?? .failed
            } catch NativeCaptureFailure.cloudCredentialChanged {
                do {
                    try await self.reviewChangedRoute(input, current: self.services.cloud?.current())
                } catch {
                    if !Task.isCancelled { self.tokenCount = .failed }
                }
            } catch {
                if !Task.isCancelled { self.tokenCount = .failed }
            }
        }
    }

    private func resetTokenCount() {
        countTask?.cancel(); countTask = nil; tokenCount = nil
    }
}
