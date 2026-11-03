public import Foundation
public import VeyrandiCore

/// Why a wishlist state cannot be set.
public enum NativeWishlistError: Error, Hashable, Sendable {
    /// The plan is missing or is not a purchase plan.
    case notAPurchasePlan
    /// Bought names no effective expense record of the current space dated today or earlier, or a record another
    /// plan already links.
    case needsConfirmedPurchase
}

/// The wishlist is the purchase plans of a book (F-059). A state change is a direct save of the life book; it
/// moves no money. Bought links an existing confirmed expense and never creates one.
public enum NativeWishlist {
    /// Sets the wishlist state of a purchase plan at `stamp.instant`. Bought needs an effective expense record of
    /// `read`'s space, dated `stamp.today` or earlier, that no other plan links.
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

    /// The effective expense records of the space, dated `today` or earlier, that the plan can mark as bought,
    /// newest first.
    public static func candidates(
        for plan: UUID, in book: NativeLifeBook, read: LedgerBook, today: FinancialDate, limit: Int = 20
    ) -> [NativeWaitCandidate] {
        let taken = linked(in: book, except: plan)
        let found = read.events.filter { !taken.contains($0.id) }
            .compactMap { candidate($0, read: read, today: today) }
            .sorted { ($0.day, $0.event.rawValue.uuidString) > ($1.day, $1.event.rawValue.uuidString) }
        return Array(found.prefix(limit))
    }

    /// The linked record of a bought plan, when it is still an effective expense of the space dated `today` or
    /// earlier.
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
