import CryptoKit
public import Foundation
public import VeyrandiCore

/// Parsed values come from the locale-aware boundary. Core validates original currencies and conversion evidence.
public struct NativeEntryAmounts: Hashable, Sendable {
    public let amount: Money
    public let received: Money?
    public let fee: Money?
    public let rate: ExchangeRateBasis?
    public init(amount: Money, received: Money? = nil, fee: Money? = nil, rate: ExchangeRateBasis? = nil) {
        self.amount = amount; self.received = received; self.fee = fee; self.rate = rate
    }
}

public enum NativeEntryPreparation {
    public static func prepare(
        _ draft: NativeEntryDraft, amounts: NativeEntryAmounts, read: FinancialEngineRead, deviceID: UUID, instant: Date
    ) throws -> NativeEntryPrepared {
        let book = read.ledger
        guard draft.prepared == nil else { throw DomainValidationError.invalidState("resolve prepared entry first") }
        guard draft.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        if !draft.ruleChoiceConfirmed, try NativeRuleSuggestion.resolve(draft, in: book) == .conflict {
            throw DomainValidationError.conflict
        }
        let source = try activeUnit(draft.source, book: book)
        try NativeEntryCounterparty.requireAvailable(draft, in: book)
        guard draft.kind != .transfer || draft.foreignCurrency == nil else {
            throw DomainValidationError.currencyMismatch
        }
        let inputCurrency = draft.foreignCurrency ?? source.currency
        if let currency = draft.amountCurrency, currency != inputCurrency {
            throw DomainValidationError.currencyMismatch
        }
        guard inputCurrency == amounts.amount.currency else { throw DomainValidationError.currencyMismatch }
        try amounts.amount.requirePositive(); try amounts.amount.requireEntryPrecision()
        let original = try checkedOriginal(draft.original, book: book)
        if let original {
            try NativePurchaseRefund.requireEdit(
                of: original, isExpense: draft.kind == .expense, amount: amounts.amount, unit: draft.source, in: book)
        }
        // A repeat draft copies the record as it was when the person chose it and changes nothing in it. A later
        // edit or Trash of that record does not block the copy; Core checks each copied reference in this book.
        if let repeated = draft.repeatedEvent { try NativeEntryReviewSupport.requireSimple(repeated) }
        let metadata = try RecordMetadata(
            spaceID: book.spaceID, createdAt: original?.metadata.createdAt ?? instant,
            updatedAt: instant)
        let placement = try placement(draft, book: book, at: instant)
        let content = try content(
            draft, amounts: amounts, source: source, place: placement.target, book: book, metadata: metadata)
        let event = try LedgerEvent(
            id: draft.eventID, metadata: metadata,
            dates: .init(
                financialDate: draft.date, event: original?.dates.event, bank: original?.dates.bank ?? .init(),
                recordedAt: original?.dates.recordedAt ?? instant), content: content
        )
        let expected: [ExpectedLedgerRevision] =
            original.map {
                [.init(target: .event(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)]
            } ?? []
        let digest = try payloadDigest(draft, amounts: amounts, deviceID: deviceID, instant: instant)
        let command = try LedgerCommand(
            identity: .init(operationID: draft.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: (placement.created.map { [.place($0)] } ?? []) + [.event(event)], authorDeviceID: deviceID,
            detailedHistory: true)
        // Exercise all Core rules before persisting review. The repository repeats them at acceptance.
        _ = try book.applying(command, at: instant)
        return .init(command: command, basis: read.basis, units: book.units)
    }

    /// A transfer has no Location row, so an expense that becomes a transfer loses its place. An earlier transfer keeps
    /// what it has.
    private static func placement(
        _ draft: NativeEntryDraft, book: LedgerBook, at instant: Date
    ) throws -> (target: ScopedReference<Place>?, created: Place?) {
        let earlier = draft.original ?? draft.repeatedEvent
        let current = earlier?.content.annotations.place
        guard draft.kind != .transfer else {
            let wasTransfer = earlier?.components.contains { $0.purpose == .transferPrincipal } ?? false
            return (wasTransfer ? current : nil, nil)
        }
        guard let choice = draft.place else { return (current, nil) }
        return try NativeRecordPlace.placement(choice, current: current, book: book, at: instant)
    }

    private static func activeUnit(_ ref: ScopedReference<AccountUnit>?, book: LedgerBook) throws -> AccountUnit {
        guard let ref else { throw DomainValidationError.missingReference("entry account") }
        try ref.require(spaceID: book.spaceID)
        guard let unit = book.units.first(where: { $0.id == ref.id }), unit.metadata.state.isActive,
            book.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { throw DomainValidationError.invalidState("inactive entry account") }
        return unit
    }

    private static func checkedOriginal(_ original: LedgerEvent?, book: LedgerBook) throws -> LedgerEvent? {
        guard let original else { return nil }
        guard book.events.contains(original), original.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        try NativeEntryReviewSupport.requireSimple(original)
        return original
    }

    private static func content(  // swiftlint:disable:this function_parameter_count
        _ draft: NativeEntryDraft, amounts: NativeEntryAmounts, source: AccountUnit,
        place: ScopedReference<Place>?, book: LedgerBook, metadata: RecordMetadata
    ) throws -> LedgerEventContent {
        let component = try EventComponent(
            id: draft.componentID, metadata: metadata, purpose: draft.kind.purpose, amount: amounts.amount,
            counterparty: draft.counterparty)
        let ref = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        var components = [component]
        let moved = try accountAmount(draft, amounts: amounts, source: source)
        let initialMovement = try AccountMovement(
            id: draft.sourceMovementID, metadata: metadata, component: ref, unit: source,
            amount: draft.kind.isIncoming ? moved : moved.negated())
        var movements = [initialMovement]
        if draft.kind == .transfer {
            let destination = try activeUnit(draft.destination, book: book)
            guard destination.id != source.id else { throw DomainValidationError.invalidValue("same transfer account") }
            let received = amounts.received ?? amounts.amount
            try received.requirePositive()
            movements.append(
                try AccountMovement(
                    id: draft.destinationMovementID, metadata: metadata, component: ref, unit: destination,
                    amount: received))
            if let fee = amounts.fee, !fee.isZero {
                let feeComponent = try EventComponent(
                    id: draft.feeID, metadata: metadata, purpose: .fee, amount: fee,
                    counterparty: (draft.original ?? draft.repeatedEvent)?.components.first { $0.purpose == .fee }?
                        .counterparty)
                components.append(feeComponent)
                movements.append(
                    try AccountMovement(
                        id: draft.feeMovementID, metadata: metadata,
                        component: .init(spaceID: book.spaceID, id: feeComponent.id), unit: source,
                        amount: fee.negated()))
            }
        } else if amounts.fee != nil || amounts.received != nil {
            throw DomainValidationError.invalidValue("nontransfer terms")
        }
        let annotations = LedgerEventAnnotations(
            note: draft.note.isEmpty ? nil : draft.note,
            conversionRates: amounts.rate.map { [$0] } ?? [], excludedFromReports: draft.excludedFromReports,
            place: place)
        let splits = try classifications(draft, components: components, metadata: metadata, book: book)
        let tags = try NativeEntryTagPreparation.links(draft, components: components, splits: splits, book: book)
        return .init(
            components: components, movements: movements, classifications: splits, tagLinks: tags,
            annotations: annotations)
    }

    /// The account moves the exact amount that the accepted rate gives, with the same rounding as the preview.
    private static func accountAmount(
        _ draft: NativeEntryDraft, amounts: NativeEntryAmounts, source: AccountUnit
    ) throws -> Money {
        guard draft.kind != .transfer else { return amounts.amount }
        guard amounts.amount.currency != source.currency else {
            guard amounts.rate == nil else { throw DomainValidationError.invalidValue("nontransfer terms") }
            return amounts.amount
        }
        let pair = CurrencyPair(source: amounts.amount.currency, destination: source.currency)
        guard let rate = amounts.rate, rate.pair == pair else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        return try MoneyCalculations.converted(amounts.amount, using: rate).money
    }

    private static func classifications(
        _ draft: NativeEntryDraft, components: [EventComponent], metadata: RecordMetadata, book: LedgerBook
    ) throws -> [ClassificationSplit] {
        guard let category = draft.category else { return [] }
        try category.require(spaceID: draft.spaceID)
        let context = draft.original ?? draft.repeatedEvent
        let prior = context?.content.classifications.first
        let component: EventComponent?
        if let prior, let context {
            if draft.original != nil {
                component = components.first { $0.id == prior.component.id }
            } else {
                let purpose = context.components.first { $0.id == prior.component.id }?.purpose
                component = components.first { $0.purpose == purpose }
            }
        } else {
            component = components.first { draft.kind == .transfer ? $0.purpose == .fee : $0.purpose != .fee }
        }
        guard let component else { throw DomainValidationError.invalidState("review classification component") }
        guard let owner = book.catalog.categories.first(where: { $0.id == category.id }),
            owner.metadata.state.isActive
                || (draft.original?.content.classifications.first?.category == category
                    && owner.metadata.state.hasFinancialEffect),
            owner.applicability.permits(component.purpose, direction: draft.kind.isIncoming ? .incoming : .outgoing)
        else { throw DomainValidationError.invalidState("unavailable entry category") }
        let split = try ClassificationSplit(
            id: draft.classificationID, metadata: metadata,
            component: .init(spaceID: draft.spaceID, id: component.id), amount: component.amount, category: category)
        return [split]
    }

    private static func payloadDigest(
        _ draft: NativeEntryDraft, amounts: NativeEntryAmounts, deviceID: UUID, instant: Date
    ) throws -> String {
        let values: [String] = [
            draft.spaceID.rawValue.uuidString, draft.eventID.rawValue.uuidString, draft.kind.rawValue,
            draft.source?.id.rawValue.uuidString ?? "", draft.destination?.id.rawValue.uuidString ?? "",
            draft.category?.id.rawValue.uuidString ?? "", draft.classificationID.rawValue.uuidString,
            draft.counterparty?.id.rawValue.uuidString ?? "",
            draft.tags.map { $0.id.rawValue.uuidString }.sorted().joined(separator: ","),
            String(draft.excludedFromReports), String(draft.ruleChoiceConfirmed),
            amounts.amount.amount.canonicalString, amounts.amount.currency.code,
            amounts.received?.amount.canonicalString ?? "", amounts.received?.currency.code ?? "",
            amounts.fee?.amount.canonicalString ?? "", amounts.fee?.currency.code ?? "",
            amounts.rate?.rate.canonicalString ?? "", amounts.rate?.provenance.source ?? "",
            String(draft.date.year), String(draft.date.month), String(draft.date.day), draft.note,
            draft.place.map(placeDigest) ?? "",
            String(draft.original?.metadata.revision.rawValue ?? 0),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    private static func placeDigest(_ choice: NativeRecordPlaceChoice) -> String {
        let position = choice.result?.location.map { "\($0.latitude),\($0.longitude)" } ?? ""
        return [
            choice.name, choice.saved?.id.rawValue.uuidString ?? "", choice.result?.name ?? "", position,
            choice.result?.address ?? "",
        ].joined(separator: "\n")
    }
}
