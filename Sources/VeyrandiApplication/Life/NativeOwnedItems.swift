public import Foundation
public import VeyrandiCore

/// Stated warranty dates and terms. They are information, not legal coverage or a submitted claim.
public struct NativeWarranty: Hashable, Sendable, Identifiable {
    public let id: EntityID<WarrantyTerms>
    public var starts: FinancialDate
    public var expires: FinancialDate?
    public var conditions: String
    /// Remind this many days before the last covered day. Nil asks for no reminder.
    public var reminderDaysBefore: Int?

    public init(
        id: EntityID<WarrantyTerms> = .init(), starts: FinancialDate, expires: FinancialDate? = nil,
        conditions: String, reminderDaysBefore: Int? = nil
    ) {
        self.id = id
        self.starts = starts
        self.expires = expires
        self.conditions = conditions
        self.reminderDaysBefore = reminderDaysBefore
    }
}

/// A thing the person owns, with its proof of purchase, a job for the hours basis, and warranty terms.
public struct NativeOwnedItem: Hashable, Sendable, Identifiable {
    public let id: EntityID<OwnedItem>
    public var name: String
    public var quantity: ExactDecimal
    public var acquired: FinancialDate?
    /// The confirmed purchase. Its attachments are the proof of the item.
    public var purchase: NativeLifeRecordLink?
    /// The job whose pay gives the hours of the purchase.
    public var hoursJob: EntityID<Job>?
    /// Nil means the terms stay unresolved.
    public var warranty: NativeWarranty?
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: EntityID<OwnedItem> = .init(), name: String, quantity: ExactDecimal = .one, acquired: FinancialDate? = nil,
        purchase: NativeLifeRecordLink? = nil, hoursJob: EntityID<Job>? = nil, warranty: NativeWarranty? = nil,
        archived: Bool = false, createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.acquired = acquired
        self.purchase = purchase
        self.hoursJob = hoursJob
        self.warranty = warranty
        self.archived = archived
        self.createdAt = createdAt
    }
}

/// A system reminder of a warranty end. The text is generic, so a locked device shows no item name.
public struct NativeWarrantyReminderRequest: Hashable, Sendable {
    /// Letters, digits, ".", and "-" only, unique for each warranty.
    public let id: String
    public let day: FinancialDate
    public let daysLeft: Int
}

/// Delivers warranty reminders: it replaces every reminder it owns. Without permission it schedules nothing.
public protocol NativeWarrantyReminderScheduler: Sendable {
    /// Returns false when nothing was scheduled, so a later call tries again.
    @discardableResult
    func replace(_ requests: [NativeWarrantyReminderRequest]) async -> Bool
    /// Asks for notification permission when the person asks for a reminder. Returns true when it is granted.
    func requestPermission() async -> Bool
}

public enum NativeOwnedItems {
    /// The dates of a warranty from Core. Nil when the item has no terms.
    public static func warrantySummary(
        _ item: NativeOwnedItem, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> WarrantyDateSummary? {
        guard let warranty = item.warranty else { return nil }
        let space = read.basis.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: item.createdAt)
        let record = try OwnedItem(
            id: item.id, metadata: metadata,
            definition: .init(name: item.name, quantity: item.quantity, acquired: item.acquired))
        let terms = try WarrantyTerms(
            id: warranty.id, metadata: metadata, item: .init(spaceID: space, id: item.id),
            coverage: .init(starts: warranty.starts, expires: warranty.expires, conditions: warranty.conditions))
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: read.ledger.units.first?.currency ?? .usd)
        return try LifeCalculationEngine.warranty(
            context: context, item: record, terms: terms, currentReadBasis: read.basis
        ).value
    }

    /// The amount of the linked purchase. Nil when the item has no purchase or its record has no effect now.
    public static func purchaseAmount(_ item: NativeOwnedItem, ledger: LedgerBook) -> Money? {
        guard let link = item.purchase else { return nil }
        return ledger.events.first { $0.id == link.event && $0.metadata.state.isActive }?
            .components.first { $0.id == link.component && $0.metadata.state.isActive }?.amount
    }

    /// Purchase components up to `today` in any currency, latest first.
    public static func purchaseSources(
        in book: LedgerBook, today: FinancialDate, limit: Int = 50
    ) -> [NativeBusinessRecords.Source] {
        let events = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= today }
            .sorted { ($0.dates.financialDate, $0.dates.recordedAt) > ($1.dates.financialDate, $1.dates.recordedAt) }
        let allowed: Set<ComponentPurpose> = [.expense, .assetPrincipal]
        let sources = events.lazy.flatMap { event in
            event.components.lazy.filter { allowed.contains($0.purpose) && $0.metadata.state.isActive }
                .map { NativeBusinessRecords.Source(event: event, component: $0) }
        }
        return Array(sources.prefix(limit))
    }

    /// Reminders from today on, for items that are not archived. A reminder day that has passed is not planned.
    public static func reminderRequests(
        _ book: NativeLifeBook, today: FinancialDate
    ) throws -> [NativeWarrantyReminderRequest] {
        try book.ownedItems.compactMap { item in
            guard !item.archived, let warranty = item.warranty, let days = warranty.reminderDaysBefore,
                let expires = warranty.expires
            else { return nil }
            let day = try expires.adding(days: -days)
            guard day >= today else { return nil }
            return .init(
                id: "warranty.\(warranty.id.rawValue.uuidString.lowercased())", day: day, daysLeft: days)
        }
        .sorted { ($0.day, $0.id) < ($1.day, $1.id) }
    }
}

extension NativeLifeRules {
    static func validate(_ item: NativeOwnedItem) throws {
        try name(item.name)
        guard item.quantity.isPositive else { throw DomainValidationError.invalidValue("owned item quantity") }
        guard let warranty = item.warranty else { return }
        guard warranty.expires.map({ $0 >= warranty.starts }) ?? true,
            DomainText.label(warranty.conditions, maximumLength: 1000) != nil,
            warranty.reminderDaysBefore.map({ (0...365).contains($0) && warranty.expires != nil }) ?? true
        else { throw DomainValidationError.invalidValue("warranty") }
    }
}
