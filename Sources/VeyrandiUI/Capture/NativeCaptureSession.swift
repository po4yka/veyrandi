public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

/// One AI-assisted entry: input, an optional data review for a cloud route, the draft review, and Save selected.
/// Nothing is saved before Save selected, and each checked card is committed through the ordinary entry path.
@MainActor @Observable
public final class NativeCaptureSession {
    public enum Phase: Hashable, Sendable { case input, reading, analyzing, review, saved }
    public enum Failure: Hashable, Sendable {
        case capture(NativeCaptureFailure), save, unsaved, noAccount
        /// A planned payment was not saved. A plan has no draft, so nothing waits in Drafts.
        case planSave
        /// The text of a receipt or a document is over its own limit, which is not the limit of typed text.
        case documentTooLong
    }

    public let source: NativeCaptureSource
    public let ledger: NativeLedgerSession
    let services: NativeCaptureServices
    /// The Text card, the edited transcript, or the text recognized from an image or a file.
    public var text = ""
    public var route: NativeCaptureRouteKind = .onDevice
    public var unitID: EntityID<AccountUnit>?
    public var selected: Set<UUID> = []
    public private(set) var phase: Phase = .input
    public private(set) var failure: Failure?
    public private(set) var cards: [NativeCaptureCard] = []
    public private(set) var notUnderstood: [String] = []
    public private(set) var savedCount = 0
    /// The planned payments among the saved cards.
    public private(set) var savedPlanCount = 0
    public var savedRecordCount: Int { savedCount - savedPlanCount }
    /// Set while the cloud route waits for the person to review the data to send.
    public private(set) var envelope: NativeCaptureEnvelope?
    public private(set) var documentName: String?
    public private(set) var pageCount = 0
    /// The receipt image that the review shows next to the extracted values. It is stored only as an attachment,
    /// cropped, when "Keep the image with the record" is on.
    public private(set) var image: Data?
    public private(set) var saving = false
    /// The reviewed draft of each card that reached the acceptance boundary. A retry reuses its exact command, so an
    /// unknown outcome cannot save the record twice.
    public private(set) var reviewed: [UUID: NativeEntryDraft] = [:]
    /// The prepared plan of each planned card that reached the acceptance boundary, for the same retry.
    private var plans: [UUID: NativeOccurrencePrepared] = [:]
    /// A card with a command at the acceptance boundary keeps its values: a retry sends that exact command.
    public func isLocked(_ card: NativeCaptureCard) -> Bool { reviewed[card.id] != nil || plans[card.id] != nil }
    /// While a command waits for its retry, the account of the review cannot change.
    public var hasRetainedCommand: Bool { !reviewed.isEmpty || !plans.isEmpty }
    /// The cards that may repeat a record or an earlier card, and the ones that the person keeps anyway.
    fileprivate var duplicates: [UUID: NativeCaptureDuplicate] = [:]
    fileprivate var keptDuplicates: Set<UUID> = []
    @ObservationIgnored private var pendingInput: NativeCaptureInput?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    /// Keeps the receipt image with each saved record. Off until the person turns it on.
    public var keepsImage = false
    /// A record was saved, but its image or its trip link was not kept. The record itself is accepted.
    public private(set) var imageNotKept = false
    @ObservationIgnored private var imageCrop = NativeCaptureCrop.full
    public private(set) var tripLinkPending = false
    /// The usage that a cloud provider reported for the last analysis.
    public private(set) var usage: NativeAIUsage?
    /// The provider's count of the input tokens of the reviewed send, after the person asks for it.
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

    /// The receipt image can be kept only when the book has an attachment store.
    public var canKeepImage: Bool { image != nil && attachments != nil }

    public var unit: AccountUnit? { units.first { $0.id == unitID } }

    /// Active units of active accounts, in book order.
    public var units: [AccountUnit] {
        guard let book = ledger.book else { return [] }
        return book.units.filter { unit in
            unit.metadata.state.isActive
                && book.accounts.contains { $0.id == unit.account.id && $0.metadata.state.isActive }
        }
    }

    /// The cloud route of Settings, resolved when the capture opens. A later change applies to the next capture.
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
        guard unitID == nil else { return }
        let defaults = try? await ledger.entryDefaultsStore.read()
        if let book = ledger.book, case .available(let unit) = defaults?.selection(in: book) {
            unitID = unit.id
        } else {
            unitID = units.first?.id
        }
    }

    // MARK: Input

    public func readImage(_ data: Data, crop: NativeCaptureCrop, today: FinancialDate, locale: Locale) {
        start(.reading) { [services] in
            let result = try await services.recognizer.recognize(imageData: data, crop: crop)
            // A recognizer need not stop on Cancel. A late result must not restart a cancelled or replaced capture.
            try Task.checkCancellation()
            self.image = data; self.imageCrop = crop
            self.accept(result, name: nil)
            self.analyze(today: today, locale: locale)
        }
    }

    /// The pages of one scan, read in order. The first page is the image that the review shows and can keep.
    /// A page with no text is left out; a scan with no text at all is unreadable.
    public func readImages(_ pages: [Data], today: FinancialDate, locale: Locale) {
        guard let first = pages.first else { return }
        start(.reading) { [services] in
            var texts: [String] = []
            var count = 0
            for page in pages {
                do {
                    let result = try await services.recognizer.recognize(imageData: page, crop: .full)
                    try Task.checkCancellation()
                    texts.append(result.text); count += result.pageCount
                } catch NativeCaptureFailure.unreadable {
                    continue
                }
            }
            guard !texts.isEmpty else { throw NativeCaptureFailure.unreadable }
            self.image = first; self.imageCrop = .full
            self.accept(.init(text: texts.joined(separator: "\n"), pageCount: count), name: nil)
            self.analyze(today: today, locale: locale)
        }
    }

    public func readFile(_ url: URL, today: FinancialDate, locale: Locale) {
        start(.reading) { [services] in
            let result = try await services.recognizer.read(fileAt: url)
            try Task.checkCancellation()
            self.image = nil
            self.accept(result, name: url.deletingPathExtension().lastPathComponent)
            self.analyze(today: today, locale: locale)
        }
    }

    private func accept(_ document: NativeCaptureDocumentText, name: String?) {
        text = document.text; pageCount = document.pageCount; documentName = name
    }

    /// The cloud route asks for the data review first when it requires one; the device route runs at once.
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
            run(cloud.extractor, input)
        } else {
            run(services.onDevice, input)
        }
    }

    /// Send after the data review. The recipient receives the input that the review lists.
    public func send() {
        guard let input = envelope?.input, let cloud else { return }
        envelope = nil; pendingInput = nil; resetTokenCount()
        run(cloud.extractor, input)
    }

    /// Close the data review without sending anything. The sheet also reports its close after Send, when no review
    /// is open; that close keeps the route.
    public func keepOnDevice(run now: Bool) {
        guard envelope != nil else { return }
        let input = pendingInput
        envelope = nil; pendingInput = nil; route = .onDevice; resetTokenCount()
        if now, let input { run(services.onDevice, input) }
    }

    private func run(_ extractor: any NativeCaptureExtractor, _ input: NativeCaptureInput) {
        start(.analyzing) { [ledger] in
            let result = try await extractor.extract(input)
            try Task.checkCancellation()
            // The initial checks need the account, so wait for the defaults before the cards appear.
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

    private func start(_ phase: Phase, _ work: @escaping @MainActor () async throws -> Void) {
        task?.cancel()
        generation += 1
        let current = generation
        let previous = self.phase == .review ? Phase.review : Phase.input
        self.phase = phase; failure = nil
        task = Task {
            do {
                try await work()
            } catch {
                // A cancelled or replaced task leaves the state to the newer one.
                guard current == self.generation else { return }
                let reason = error as? NativeCaptureFailure
                if !(error is CancellationError), reason != .cancelled { self.failure = .capture(reason ?? .failed) }
                self.phase = previous
            }
        }
    }

    /// Cancel stops reading or analysis and saves nothing.
    public func cancel() {
        task?.cancel(); task = nil; generation += 1
        if phase == .reading || phase == .analyzing { phase = .input }
    }

    /// Back to the input with the same text, for another try.
    public func editInput() {
        cancel(); phase = .input; cards = []; notUnderstood = []; selected = []; reviewed = [:]; plans = [:]
        duplicates = [:]; keptDuplicates = []
        imageNotKept = false; tripLinkPending = false
    }

    // MARK: Review

    public func remove(_ card: NativeCaptureCard) {
        cards.removeAll { $0.id == card.id }; selected.remove(card.id); reviewed[card.id] = nil
        plans[card.id] = nil
        refreshDuplicates()
    }

    /// Removes one copy: the same text can be in the input twice, and each copy is its own passage.
    public func ignore(_ passage: String) {
        if let index = notUnderstood.firstIndex(of: passage) { notUnderstood.remove(at: index) }
    }

    public func setCategory(_ category: VeyrandiCore.Category?, for card: NativeCaptureCard) {
        guard !isLocked(card), let index = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[index].category = category.map { .init(spaceID: ledger.spaceID, id: $0.id) }
        cards[index].categoryName = category?.name
    }

    /// Changing the account checks the cards again against its currency.
    public func selectUnit(_ id: EntityID<AccountUnit>?) {
        guard !hasRetainedCommand else { return }
        unitID = id
        refreshDuplicates()
        let ready = Set(
            cards.filter { NativeCaptureReview.money($0, unit: unit) != nil && !needsDecision($0) }.map(\.id))
        selected = selected.intersection(ready)
    }

    public func formDraft(for card: NativeCaptureCard, today: FinancialDate, locale: Locale) -> NativeEntryDraft {
        NativeCaptureReview.formDraft(card, spaceID: ledger.spaceID, unit: unit, today: today, locale: locale)
    }
}

extension NativeCaptureSession {
    /// The record or earlier card that this card may repeat, until the person keeps both.
    public func duplicate(of card: NativeCaptureCard) -> NativeCaptureDuplicate? {
        keptDuplicates.contains(card.id) ? nil : duplicates[card.id]
    }

    /// A possible duplicate and an unanswered invoice stay out of Save selected until the person answers.
    public func needsDecision(_ card: NativeCaptureCard) -> Bool {
        duplicate(of: card) != nil || card.item.issues.contains(.invoice)
    }

    public func keepBoth(_ card: NativeCaptureCard) {
        keptDuplicates.insert(card.id)
        if !needsDecision(card), NativeCaptureReview.money(card, unit: unit) != nil { selected.insert(card.id) }
    }

    /// The Recorded answer of an invoice: it was paid today.
    public func recordInvoice(_ card: NativeCaptureCard, today: FinancialDate) {
        answer(card) { NativeCaptureReview.recorded($0, today: today) }
    }

    /// The Planned answer of an invoice or a clear repeat: Save selected saves a planned payment, not a record.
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

extension NativeCaptureSession {
    /// Saves each checked card in order. A failure stops at that card; saved cards leave the review. A card that
    /// reached the acceptance boundary keeps its draft in Drafts, and a retry commits the same command again.
    /// Unchecked cards stay in the review for a decision.
    public func save(today: FinancialDate, locale: Locale) async {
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
        switch await ledger.abandonReviewedCommand(
            operationID: operationID, payloadDigest: command.identity.payloadDigest, expectedBasis: basis)
        {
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

public enum NativeCaptureTokenCount: Hashable, Sendable { case counting, counted(Int), failed }

extension NativeCaptureSession {
    /// The reviewed send can be counted: the recipient has a count endpoint.
    public var canCountTokens: Bool { envelope != nil && cloud?.countTokens != nil }

    /// Counts the input tokens of the reviewed send with its recipient. The person asks for it, because the count
    /// sends the same data to the same recipient. A failed count does not block Send.
    public func countTokens() {
        guard let input = envelope?.input, let count = cloud?.countTokens else { return }
        countTask?.cancel()
        tokenCount = .counting
        countTask = Task {
            let value = try? await count(input)
            guard !Task.isCancelled else { return }
            self.tokenCount = value.map { .counted($0) } ?? .failed
        }
    }

    private func resetTokenCount() {
        countTask?.cancel(); countTask = nil; tokenCount = nil
    }
}
