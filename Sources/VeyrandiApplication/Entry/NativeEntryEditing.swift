import Foundation
public import VeyrandiCore

extension NativeEntryDraft {
    /// A simple event can be corrected without dropping retained payee, place, exclusion or classification.
    public static func editing(
        _ event: LedgerEvent, book: LedgerBook, inputLocaleIdentifier: String? = nil
    ) throws -> NativeEntryDraft {
        try NativeEntryReviewSupport.requireSimple(event)
        guard book.events.contains(event), event.metadata.state.isActive,
            event.content.annotations.transferTopology == .local,
            let principal = event.components.first(where: { $0.purpose != .fee }),
            event.components.filter({ $0.purpose != .fee }).count == 1,
            let kind = NativeEntryKind.allCases.first(where: { $0.purpose == principal.purpose }),
            let source = event.movements.first(where: {
                $0.component.id == principal.id && (kind.isIncoming ? $0.amount.isPositive : $0.amount.isNegative)
            })
        else { throw DomainValidationError.invalidState("entry requires detailed review") }
        let destination =
            kind == .transfer
            ? event.movements.first(where: {
                $0.component.id == principal.id && $0.amount.isPositive
            }) : nil
        let fee = event.components.first(where: { $0.purpose == .fee })
        let feeMovement = fee.flatMap { component in event.movements.first(where: { $0.component.id == component.id }) }
        let value = NativeEntryDraft(
            spaceID: book.spaceID, date: event.dates.financialDate, kind: kind,
            inputLocaleIdentifier: inputLocaleIdentifier ?? Locale.current.identifier)
        return try .init(
            id: value.id, spaceID: book.spaceID, kind: kind, inputLocaleIdentifier: value.inputLocaleIdentifier,
            amountText: principal.amount.amount.canonicalString,
            receivedText: destination?.amount.amount.canonicalString ?? "",
            feeText: fee?.amount.amount.canonicalString ?? "",
            rateText: event.content.conversionRates.first?.rate.canonicalString ?? "", source: source.accountUnit,
            destination: destination?.accountUnit, category: event.content.classifications.first?.category,
            date: event.dates.financialDate, note: event.content.note ?? "",
            operationID: value.operationID, eventID: event.id, componentID: principal.id,
            classificationID: event.content.classifications.first?.id ?? value.classificationID,
            feeID: fee?.id ?? value.feeID,
            sourceMovementID: source.id, destinationMovementID: destination?.id ?? value.destinationMovementID,
            feeMovementID: feeMovement?.id ?? value.feeMovementID, originalUnits: book.units, original: event,
            counterparty: principal.counterparty, tags: event.eventTags,
            excludedFromReports: event.content.annotations.excludedFromReports,
            amountCurrency: principal.amount.currency,
            foreignCurrency: source.amount.currency == principal.amount.currency ? nil : principal.amount.currency)
    }
}

/// The simple form must represent every original part before it can edit or repeat an event.
enum NativeEntryReviewSupport {
    static func requireSimple(_ event: LedgerEvent) throws {
        let principals = event.components.filter { $0.purpose != .fee }
        let fees = event.components.filter { $0.purpose == .fee }
        guard event.content.annotations.transferTopology == .local,
            principals.count == 1, let principal = principals.first, principal.purpose != .refund,
            NativeEntryKind.allCases.contains(where: { $0.purpose == principal.purpose }),
            fees.count <= 1, principal.purpose == .transferPrincipal || fees.isEmpty,
            event.content.classifications.count <= 1,
            event.content.classifications.allSatisfy({ split in
                split.category != nil
                    && event.components.contains { $0.id == split.component.id && $0.amount == split.amount }
            })
        else { throw DomainValidationError.invalidState("entry requires detailed review") }
        try requireMovements(event, principal: principal, fee: fees.first)
    }

    private static func requireMovements(_ event: LedgerEvent, principal: EventComponent, fee: EventComponent?) throws {
        let sides = event.movements.filter { $0.component.id == principal.id }
        let transfer = principal.purpose == .transferPrincipal
        let incoming = principal.purpose == .income
        guard sides.count == (transfer ? 2 : 1),
            let source = sides.first(where: {
                incoming ? $0.amount.isPositive : $0.amount.isNegative
            }),
            source.amount.currency == principal.amount.currency || !transfer,
            !transfer || sides.contains(where: { $0.amount.isPositive && $0.accountUnit != source.accountUnit }),
            event.content.conversionRates.count <= 1
        else { throw DomainValidationError.invalidState("entry requires detailed review") }
        if let fee {
            let movements = event.movements.filter { $0.component.id == fee.id }
            guard movements.count == 1, movements.first?.accountUnit == source.accountUnit,
                fee.amount.currency == principal.amount.currency
            else { throw DomainValidationError.invalidState("entry requires detailed review") }
        }
    }
}

extension LedgerEvent {
    /// True when the entry form can edit this record: one simple expense, income, or transfer.
    /// A refund stays out: a purchase counts its refund records against its limit, and the form cannot see that link.
    public var isEditableInEntryForm: Bool { (try? NativeEntryReviewSupport.requireSimple(self)) != nil }
}
