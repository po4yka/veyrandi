import Foundation
public import VeyrandiCore

extension NativeEntryDraft {
    /// A simple event can be corrected without dropping retained payee, place, exclusion or classification.
    public static func editing(_ event: LedgerEvent, book: LedgerBook, inputLocaleIdentifier: String? = nil) throws
        -> NativeEntryDraft {
        guard book.events.contains(event), event.metadata.state.isActive,
            event.content.annotations.transferTopology == .local,
            let principal = event.components.first(where: { $0.purpose != .fee }),
            event.components.filter({ $0.purpose != .fee }).count == 1,
            let kind = NativeEntryKind.allCases.first(where: {
                switch $0 {
                case .expense: principal.purpose == .expense
                case .income: principal.purpose == .income
                case .transfer: principal.purpose == .transferPrincipal
                }
            }),
            let source = event.movements.first(where: {
                $0.component.id == principal.id && (kind == .income ? $0.amount.isPositive : $0.amount.isNegative)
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
            destination: destination?.accountUnit, date: event.dates.financialDate, note: event.content.note ?? "",
            operationID: value.operationID, eventID: event.id, componentID: principal.id, feeID: fee?.id ?? value.feeID,
            sourceMovementID: source.id, destinationMovementID: destination?.id ?? value.destinationMovementID,
            feeMovementID: feeMovement?.id ?? value.feeMovementID, originalUnits: book.units, original: event)
    }
}
