import Foundation
import VeyrandiCore

/// Owner decision 2026-11-08: a split part can move money to another account of the person. The expense keeps its
/// identity, its movement and the spending parts; each transfer part is a transfer principal that leaves the
/// purchase account and reaches the other account. The account of the purchase keeps one total.
enum NativeRecordSplitTransfer {
    static func event(
        _ event: LedgerEvent, parts: [NativeRecordSplitPart], splits: [ClassificationSplit], book: LedgerBook
    ) throws -> LedgerEvent {
        guard let component = event.components.first,
            let movement = event.movements.first(where: { $0.component.id == component.id }),
            event.movements.count == 1, movement.amount.currency == component.amount.currency,
            let source = activeUnit(movement.accountUnit.id, in: book)
        else { throw DomainValidationError.invalidState("split source") }
        let spending = parts.filter { $0.transfer == nil }
        guard !spending.isEmpty else { throw DomainValidationError.invalidValue("split parts") }
        let kept = try spending.reduce(Money(.zero, currency: component.amount.currency)) { try $0.adding($1.amount) }
        // Linked refunds stay within the spending that is left.
        try NativePurchaseRefund.requireEdit(
            of: event, isExpense: true, amount: kept, unit: movement.accountUnit, in: book)
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: component.id)
        var components = [
            try EventComponent(
                id: component.id, metadata: component.metadata, purpose: .expense, amount: kept,
                counterparty: component.counterparty)
        ]
        var movements = [
            try AccountMovement(
                id: movement.id, metadata: movement.metadata, component: reference, unit: source,
                amount: kept.negated())
        ]
        for part in parts {
            guard let target = part.transfer else { continue }
            try target.require(spaceID: book.spaceID)
            guard part.category == nil, target.id != source.id, let destination = activeUnit(target.id, in: book),
                destination.currency == part.amount.currency
            else { throw DomainValidationError.invalidValue("split transfer") }
            let principal = try EventComponent(
                metadata: component.metadata, purpose: .transferPrincipal, amount: part.amount)
            let side = ScopedReference<EventComponent>(spaceID: book.spaceID, id: principal.id)
            components.append(principal)
            movements.append(
                try AccountMovement(
                    metadata: component.metadata, component: side, unit: source, amount: part.amount.negated()))
            movements.append(
                try AccountMovement(
                    metadata: component.metadata, component: side, unit: destination, amount: part.amount))
        }
        return try NativeRecordCommand.event(event) { content in
            .init(
                components: components, movements: movements, classifications: splits, tagLinks: content.tagLinks,
                annotations: content.annotations)
        }
    }

    /// The record before its transfer split, from its retained history, with the current note and other details.
    static func restored(_ event: LedgerEvent, in book: LedgerBook) throws -> LedgerEvent {
        let target = LedgerEntityReference.event(.init(spaceID: book.spaceID, id: event.id))
        let history = book.revisions.filter { $0.target == target }.sorted { $0.revision > $1.revision }
        for record in history {
            guard case .event(let before, _)? = record.detailedChange?.before,
                !before.components.contains(where: { $0.purpose == .transferPrincipal })
            else { continue }
            let parts = Set(before.classifications.map(\.id))
            let links = event.content.tagLinks.filter { link in
                if case .split(let split) = link.target { return parts.contains(split.id) }
                return true
            }
            return try NativeRecordCommand.event(event) { content in
                .init(
                    components: before.components, movements: before.movements,
                    classifications: before.classifications, tagLinks: links, annotations: content.annotations)
            }
        }
        throw DomainValidationError.invalidState("split source")
    }

    private static func activeUnit(_ id: EntityID<AccountUnit>, in book: LedgerBook) -> AccountUnit? {
        book.units.first { $0.id == id && $0.metadata.state.isActive }
    }
}
