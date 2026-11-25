public import Foundation
public import VeyrandiCore

public enum NativeWishlistError: Error, Hashable, Sendable {
    case notAPurchasePlan
    case needsConfirmedPurchase
}

public enum NativeWishlist {
    public static func set(
        _ state: NativeWishlistState, plan id: UUID, in book: inout NativeLifeBook, read: LedgerBook,
        at stamp: (today: FinancialDate, instant: Date)
    ) throws {
        let (today, instant) = stamp
        guard let index = book.plans.firstIndex(where: { $0.id == id }), book.plans[index].kind == .purchase else {
            throw NativeWishlistError.notAPurchasePlan
        }
        if case .bought(let event) = state {
            guard confirmed(event, read: read, today: today) != nil, !linked(in: book, except: id).contains(event)
            else {
                throw NativeWishlistError.needsConfirmedPurchase
            }
        }
        book.plans[index].wishlist = state
        book.plans[index].updatedAt = max(instant, book.plans[index].createdAt)
    }

    public static func candidates(
        for plan: UUID, in book: NativeLifeBook, read: LedgerBook, today: FinancialDate, limit: Int = 20
    ) -> [NativeWaitCandidate] {
        let taken = linked(in: book, except: plan)
        let found = read.events.filter { !taken.contains($0.id) }
            .compactMap { candidate($0, read: read, today: today) }
            .sorted { ($0.day, $0.event.rawValue.uuidString) > ($1.day, $1.event.rawValue.uuidString) }
        return Array(found.prefix(limit))
    }

    public static func confirmed(
        _ event: EntityID<LedgerEvent>, read: LedgerBook, today: FinancialDate
    ) -> NativeWaitCandidate? {
        read.events.first { $0.id == event }.flatMap { candidate($0, read: read, today: today) }
    }

    private static func candidate(
        _ record: LedgerEvent, read: LedgerBook, today: FinancialDate
    ) -> NativeWaitCandidate? {
        guard record.metadata.state.isActive, record.metadata.spaceID == read.spaceID,
            record.dates.financialDate <= today,
            let expense = record.components.first(where: { $0.purpose == .expense && $0.amount.isPositive })
        else { return nil }
        let payee = expense.counterparty.flatMap { reference in
            read.catalog.counterparties.first { $0.id == reference.id }?.name
        }
        return .init(event: record.id, day: record.dates.financialDate, amount: expense.amount, payee: payee)
    }

    private static func linked(in book: NativeLifeBook, except plan: UUID) -> Set<EntityID<LedgerEvent>> {
        Set(
            book.plans.compactMap { other in
                if other.id != plan, case .bought(let event) = other.wishlist { return event }
                return nil
            })
    }
}
