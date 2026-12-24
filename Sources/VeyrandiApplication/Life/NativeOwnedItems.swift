public import Foundation
public import VeyrandiCore

public struct NativeWarranty: Hashable, Sendable, Identifiable {
    public let id: EntityID<WarrantyTerms>
    public var starts: FinancialDate
    public var expires: FinancialDate?
    public var conditions: String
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

public struct NativeOwnedItem: Hashable, Sendable, Identifiable {
    public let id: EntityID<OwnedItem>
    public var name: String
    public var quantity: ExactDecimal
    public var acquired: FinancialDate?
    public var lastDay: FinancialDate?
    public var purchase: NativeLifeRecordLink?
    public var hoursJob: EntityID<Job>?
    public var warranty: NativeWarranty?
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: EntityID<OwnedItem> = .init(), name: String, quantity: ExactDecimal = .one, acquired: FinancialDate? = nil,
        lastDay: FinancialDate? = nil, purchase: NativeLifeRecordLink? = nil, hoursJob: EntityID<Job>? = nil,
        warranty: NativeWarranty? = nil, archived: Bool = false, createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.acquired = acquired
        self.lastDay = lastDay
        self.purchase = purchase
        self.hoursJob = hoursJob
        self.warranty = warranty
        self.archived = archived
        self.createdAt = createdAt
    }
}

public struct NativeWarrantyReminderRequest: Hashable, Sendable {
    public let id: String
    public let day: FinancialDate
    public let daysLeft: Int
}

public protocol NativeWarrantyReminderScheduler: Sendable {
    @discardableResult
    func replace(_ requests: [NativeWarrantyReminderRequest]) async -> Bool
    func requestPermission() async -> Bool
}

public enum NativeOwnedItems {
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

    public static func purchase(
        _ item: NativeOwnedItem, ledger: LedgerBook
    ) -> (amount: Money, day: FinancialDate)? {
        guard let link = item.purchase,
            let event = ledger.event(id: link.event), event.metadata.state.isActive,
            let component = event.components.first(where: { $0.id == link.component && $0.metadata.state.isActive })
        else { return nil }
        return (component.amount, event.dates.financialDate)
    }

    public static func endsBeforePurchase(_ item: NativeOwnedItem, ledger: LedgerBook) -> Bool {
        guard item.acquired == nil, let last = item.lastDay, let purchase = purchase(item, ledger: ledger) else {
            return false
        }
        return last < purchase.day
    }

    public static func purchaseSources(
        in book: LedgerBook, today: FinancialDate, limit: Int = 50
    ) -> [NativeSourceRecords.Source] {
        let events = book.events.filter { $0.metadata.state.isActive && $0.dates.financialDate <= today }
            .sorted { ($0.dates.financialDate, $0.dates.recordedAt) > ($1.dates.financialDate, $1.dates.recordedAt) }
        let allowed: Set<ComponentPurpose> = [.expense, .assetPrincipal]
        let sources = events.lazy.flatMap { event in
            event.components.lazy.filter { allowed.contains($0.purpose) && $0.metadata.state.isActive }
                .map { NativeSourceRecords.Source(event: event, component: $0) }
        }
        return Array(sources.prefix(limit))
    }

    public static func reminderRequests(
        _ book: NativeLifeBook, today: FinancialDate
    ) throws -> [NativeWarrantyReminderRequest] {
        try book.ownedItems.compactMap { item in
            guard !item.archived, let warranty = item.warranty, let days = warranty.reminderDaysBefore,
                let expires = warranty.expires
            else { return nil }
            let day = try expires.adding(days: -days)
            guard day >= today, item.lastDay.map({ day <= $0 }) ?? true else { return nil }
            return .init(
                id: "warranty.\(warranty.id.rawValue.uuidString.lowercased())", day: day, daysLeft: days)
        }
        .sorted { ($0.day, $0.id) < ($1.day, $1.id) }
    }
}

extension NativeLifeRules {
    static func validate(_ item: NativeOwnedItem) throws {
        try NativeRecordChecks.name(item.name)
        guard item.quantity.isPositive else { throw DomainValidationError.invalidValue("owned item quantity") }
        if let first = item.acquired, let last = item.lastDay, last < first {
            throw DomainValidationError.invalidValue("owned item last day")
        }
        guard let warranty = item.warranty else { return }
        guard warranty.expires.map({ $0 >= warranty.starts }) ?? true,
            DomainText.label(warranty.conditions, maximumLength: 1000) != nil,
            warranty.reminderDaysBefore.map({ (0...365).contains($0) && warranty.expires != nil }) ?? true
        else { throw DomainValidationError.invalidValue("warranty") }
    }
}
