import Foundation
public import VeyrandiCore

/// A recent accepted manual operation is an input source, not an automatic payment or a recurrence.
public struct NativeEntryRecentOperation: Hashable, Sendable {
    public let event: LedgerEvent
    public let kind: NativeEntryKind
    public let source: AccountUnit
    public let destination: AccountUnit?
    public let amount: Money
    public let received: Money?
    public let fee: Money?

    public init(event: LedgerEvent, book: LedgerBook) throws {
        let draft = try NativeEntryDraft.editing(event, book: book)
        guard let source = book.units.first(where: { $0.id == draft.source?.id }), source.metadata.state.isActive,
            book.accounts.contains(where: { $0.id == source.account.id && $0.metadata.state.isActive }),
            let principal = event.components.first(where: { $0.purpose != .fee })
        else { throw DomainValidationError.invalidState("unavailable recent account") }
        let destination = book.units.first { $0.id == draft.destination?.id }
        if draft.kind == .transfer {
            guard let destination, destination.metadata.state.isActive,
                book.accounts.contains(where: { $0.id == destination.account.id && $0.metadata.state.isActive })
            else { throw DomainValidationError.invalidState("unavailable recent account") }
        }
        self.event = event; kind = draft.kind; self.source = source; self.destination = destination
        amount = principal.amount
        // Only a transfer has a second side. The positive movement of an income is the amount itself.
        received =
            draft.kind == .transfer
            ? event.movements.first { $0.component.id == principal.id && $0.amount.isPositive }?.amount : nil
        fee = event.components.first { $0.purpose == .fee }?.amount
    }

    public static func recent(in book: LedgerBook, asOf date: FinancialDate) throws -> [Self] {
        let ordered = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= date }.sorted {
            if $0.dates.financialDate != $1.dates.financialDate {
                return $0.dates.financialDate > $1.dates.financialDate
            }
            if $0.dates.recordedAt != $1.dates.recordedAt { return $0.dates.recordedAt > $1.dates.recordedAt }
            return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
        }
        var seen = Set<SemanticKey>(), selected: [Self] = []
        for event in ordered {
            do {
                let operation = try Self(event: event, book: book)
                if seen.insert(SemanticKey(operation)).inserted { selected.append(operation) }
                if selected.count == 3 { break }
            } catch DomainValidationError.invalidState(let reason) {
                guard ["entry requires detailed review", "unavailable recent account"].contains(reason) else {
                    throw DomainValidationError.invalidState(reason)
                }
            }
        }
        return selected
    }
}

private struct SemanticKey: Hashable {
    struct Rate: Hashable {
        let pair: CurrencyPair
        let rate: ExactDecimal
        let provenance: RateProvenance
        init(_ value: ExchangeRateBasis) { pair = value.pair; rate = value.rate; provenance = value.provenance }
    }
    struct Classification: Hashable {
        let purpose: ComponentPurpose?
        let amount: Money
        let category: ScopedReference<VeyrandiCore.Category>?
    }
    let kind: NativeEntryKind
    let amount: Money
    let source: ScopedReference<AccountUnit>
    let destination: ScopedReference<AccountUnit>?
    let received: Money?
    let fee: Money?
    let note: String?
    let party: ScopedReference<Counterparty>?
    let feeParty: ScopedReference<Counterparty>?
    let rates: [Rate]
    let classifications: [Classification]
    let tags: Set<SemanticTag>
    let excluded: Bool
    let place: ScopedReference<Place>?
    init(_ value: NativeEntryRecentOperation) {
        kind = value.kind; amount = value.amount
        source = .init(spaceID: value.source.metadata.spaceID, id: value.source.id)
        destination = value.destination.map { .init(spaceID: $0.metadata.spaceID, id: $0.id) }
        received = value.received; fee = value.fee
        note = value.event.content.note
        party = value.event.components.first { $0.purpose != .fee }?.counterparty
        feeParty = value.event.components.first { $0.purpose == .fee }?.counterparty
        rates = value.event.content.conversionRates.map(Rate.init)
        classifications = value.event.content.classifications.map { split in
            .init(
                purpose: value.event.components.first { $0.id == split.component.id }?.purpose,
                amount: split.amount, category: split.category)
        }
        excluded = value.event.content.annotations.excludedFromReports
        place = value.event.content.annotations.place
        tags = Set(value.event.content.tagLinks.map { SemanticTag($0, event: value.event) })
    }
}

private struct SemanticTag: Hashable {
    enum Target: Hashable {
        case event
        case component(ComponentPurpose?)
        case split(ComponentPurpose?, ScopedReference<VeyrandiCore.Category>?, Money?)
    }
    let target: Target
    let tag: ScopedReference<Tag>
    init(_ link: TagLink, event: LedgerEvent) {
        tag = link.tag
        switch link.target {
        case .event: target = .event
        case .component(let reference):
            target = .component(event.components.first { $0.id == reference.id }?.purpose)
        case .split(let reference):
            let split = event.content.classifications.first { $0.id == reference.id }
            target = .split(
                event.components.first { $0.id == split?.component.id }?.purpose, split?.category, split?.amount)
        }
    }
}

extension NativeEntryDraft {
    /// New identities and today's date; all original input context remains available for explicit review.
    public static func repeating(
        _ operation: NativeEntryRecentOperation, book: LedgerBook, date: FinancialDate,
        inputLocaleIdentifier: String
    ) throws -> Self {
        guard book.events.contains(operation.event), operation.event.metadata.spaceID == book.spaceID else {
            throw DomainValidationError.scopeMismatch
        }
        var value = NativeEntryDraft(
            spaceID: book.spaceID, date: date, kind: operation.kind,
            inputLocaleIdentifier: inputLocaleIdentifier)
        value.source = .init(spaceID: book.spaceID, id: operation.source.id)
        value.destination = operation.destination.map { .init(spaceID: book.spaceID, id: $0.id) }
        value.amountText = operation.amount.amount.canonicalString
        value.receivedText = operation.received?.amount.canonicalString ?? ""
        value.feeText = operation.fee?.amount.canonicalString ?? ""
        value.rateText = operation.event.content.conversionRates.first?.rate.canonicalString ?? ""
        value.note = operation.event.content.note ?? ""
        value.originalUnits = book.units
        value.repeatedEvent = operation.event
        value.amountCurrency = operation.amount.currency
        value.foreignCurrency = operation.source.currency == operation.amount.currency ? nil : operation.amount.currency
        value.tags = operation.event.eventTags
        value.excludedFromReports = operation.event.content.annotations.excludedFromReports
        value.category = operation.event.content.classifications.first?.category
        value.counterparty = operation.event.components.first { $0.purpose != .fee }?.counterparty
        return value
    }
}
