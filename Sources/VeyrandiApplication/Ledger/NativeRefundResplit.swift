import Foundation
import VeyrandiCore

enum NativeRefundResplit {
    typealias Part = (amount: Money, category: ScopedReference<VeyrandiCore.Category>?)

    static func events(after purchase: LedgerEvent, before: LedgerEvent, in book: LedgerBook) throws -> [LedgerEvent] {
        guard let component = purchase.components.first(where: { $0.purpose == .expense }) else { return [] }
        let shares = purchase.content.classifications.filter { $0.component.id == component.id }
        let earlier = Set(before.content.classifications.compactMap(\.category?.id))
        var refunded = Money(.zero, currency: component.amount.currency)
        var result: [LedgerEvent] = []
        for refund in refunds(of: component, purchase: purchase, in: book) {
            let part = refund.components[0]
            let linked = try refund.content.annotations.refundLinks.filter { $0.metadata.state.hasFinancialEffect }
                .reduce(Money(.zero, currency: part.amount.currency)) { try $0.adding($1.amount) }
            var values = try parts(of: linked, refunded: refunded, shares: shares)
            refunded = try refunded.adding(linked)
            let derived = refund.content.classifications.allSatisfy { split in
                split.category.map { earlier.contains($0.id) } ?? true
            }
            guard shares.contains(where: { $0.category != nil }) || derived else { continue }
            let rest = try part.amount.subtracting(linked)
            if rest.isPositive { values.append((rest, nil)) }
            let splits = try classifications(of: refund, part: part, values: values, in: book)
            let old = refund.content.classifications
            let same = splits.map(\.category) == old.map(\.category) && splits.map(\.amount) == old.map(\.amount)
            if same { continue }
            let removed = Set(refund.content.classifications.map(\.id)).subtracting(splits.map(\.id))
            let tags = refund.content.tagLinks.filter { link in
                if case .split(let split) = link.target { return !removed.contains(split.id) }
                return true
            }
            result.append(try NativeRecordCommand.event(refund) { $0.with(classifications: splits, tagLinks: tags) })
        }
        return result
    }

    private static func refunds(of component: EventComponent, purchase: LedgerEvent, in book: LedgerBook)
        -> [LedgerEvent]
    {
        book.events.filter { refund in
            let links = refund.content.annotations.refundLinks.filter { $0.metadata.state.hasFinancialEffect }
            return refund.metadata.state.isActive && refund.id != purchase.id && !links.isEmpty
                && links.allSatisfy { $0.purchase?.id == component.id } && refund.components.count == 1
                && refund.components[0].purpose == .refund
                && refund.components[0].amount.currency == component.amount.currency
        }
        .sorted {
            ($0.dates.financialDate, $0.dates.recordedAt, $0.id.rawValue.uuidString)
                < ($1.dates.financialDate, $1.dates.recordedAt, $1.id.rawValue.uuidString)
        }
    }

    private static func parts(of amount: Money, refunded: Money, shares: [ClassificationSplit]) throws -> [Part] {
        guard shares.contains(where: { $0.category != nil }) else { return amount.isPositive ? [(amount, nil)] : [] }
        let weights = try shares.map { try WeightedShare(recipientID: $0.id.rawValue, weight: $0.amount.amount) }
        var values = try MoneyAllocator.allocate(try amount.adding(refunded), shares: weights).map(\.amount)
        if !refunded.isZero {
            let before = try MoneyAllocator.allocate(refunded, shares: weights).map(\.amount)
            let difference = try zip(values, before).map { try $0.subtracting($1) }
            values =
                difference.contains(where: \.isNegative)
                ? try MoneyAllocator.allocate(amount, shares: weights).map(\.amount) : difference
        }
        return zip(values, shares.map(\.category)).filter { $0.0.isPositive }.map { ($0.0, $0.1) }
    }

    private static func classifications(
        of refund: LedgerEvent, part: EventComponent, values: [Part], in book: LedgerBook
    ) throws -> [ClassificationSplit] {
        guard values.contains(where: { $0.category != nil }) else { return [] }
        let reference = ScopedReference<EventComponent>(spaceID: book.spaceID, id: part.id)
        let existing = refund.content.classifications
        return try values.enumerated().map { index, value in
            let earlier = existing.indices.contains(index) ? existing[index] : nil
            return try ClassificationSplit(
                id: earlier?.id ?? .init(), metadata: earlier?.metadata ?? part.metadata, component: reference,
                amount: value.amount, category: value.category)
        }
    }
}
