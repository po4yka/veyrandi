public import Foundation
public import VeyrandiCore

/// Why a set of plan filters cannot be applied.
public enum NativePlanDiscoveryError: Error, Hashable, Sendable {
    /// The Date through day is before the Date from day.
    case endBeforeStart
}

/// Plan discovery of one book (F-200): the All, Purchases, and Expenses views, search, filters, the sort, and the
/// summary. It reads the life book only; it never changes a plan or money.
public enum NativePlanDiscovery {
    public enum View: String, Hashable, Sendable, CaseIterable {
        case all, purchases, expenses

        /// Expenses are every kind except a purchase.
        public func contains(_ kind: PlanKind) -> Bool {
            switch self {
            case .all: true
            case .purchases: kind == .purchase
            case .expenses: kind != .purchase
            }
        }
    }

    public enum ArchiveVisibility: String, Hashable, Sendable, CaseIterable {
        case current, includeArchived, archivedOnly

        func contains(archived: Bool) -> Bool {
            switch self {
            case .current: !archived
            case .includeArchived: true
            case .archivedOnly: archived
            }
        }
    }

    /// The filters of the Plans page. Nil means every value. Cancelled plans stay hidden unless a status filter
    /// names them or `showCancelled` is on.
    public struct Filters: Hashable, Sendable {
        public var kinds: Set<PlanKind>?
        public var statuses: Set<NativePlanStatus>?
        public var category: EntityID<VeyrandiCore.Category>?
        public var from: FinancialDate?
        public var through: FinancialDate?
        public var archive: ArchiveVisibility
        public var showCancelled: Bool

        public init(
            kinds: Set<PlanKind>? = nil, statuses: Set<NativePlanStatus>? = nil,
            category: EntityID<VeyrandiCore.Category>? = nil, from: FinancialDate? = nil,
            through: FinancialDate? = nil, archive: ArchiveVisibility = .current, showCancelled: Bool = false
        ) {
            self.kinds = kinds
            self.statuses = statuses
            self.category = category
            self.from = from
            self.through = through
            self.archive = archive
            self.showCancelled = showCancelled
        }

        public func validate() throws {
            if let from, let through, through < from { throw NativePlanDiscoveryError.endBeforeStart }
        }

        func matches(_ plan: NativePlan) -> Bool {
            guard archive.contains(archived: plan.archived), kinds?.contains(plan.kind) ?? true else { return false }
            if let statuses {
                guard statuses.contains(plan.status) else { return false }
            } else if plan.status == .cancelled, !showCancelled {
                return false
            }
            if let category, plan.category != category { return false }
            if from != nil || through != nil {
                guard let target = plan.targetDate else { return false }
                if let from, target < from { return false }
                if let through, target > through { return false }
            }
            return true
        }
    }

    /// The count of active and on-hold plans and their estimated total.
    public struct Summary: Hashable, Sendable {
        public let count: Int
        /// The exact sum when every counted estimate has one currency; nil when the currencies differ.
        public let estimated: Money?
        /// True when a counted plan has no estimate or the currencies differ.
        public let partial: Bool

        public init(count: Int, estimated: Money?, partial: Bool) {
            self.count = count
            self.estimated = estimated
            self.partial = partial
        }
    }

    /// The plans of the view that match the search text and the filters: cancelled plans last, then by target
    /// date (plans without one after dated plans), then by name. Invalid filters match nothing.
    public static func plans(
        _ book: NativeLifeBook, view: View, search: String, filters: Filters, locale: Locale
    ) -> [NativePlan] {
        guard (try? filters.validate()) != nil else { return [] }
        let query = fold(search.trimmingCharacters(in: .whitespacesAndNewlines), locale: locale)
        return book.plans.filter { plan in
            view.contains(plan.kind) && filters.matches(plan)
                && (query.isEmpty
                    || [plan.name, plan.note ?? ""].contains { fold($0, locale: locale).contains(query) })
        }
        .sorted { lhs, rhs in
            let cancelled = (lhs.status == .cancelled, rhs.status == .cancelled)
            if cancelled.0 != cancelled.1 { return !cancelled.0 }
            if lhs.targetDate != rhs.targetDate {
                guard let left = lhs.targetDate else { return false }
                guard let right = rhs.targetDate else { return true }
                return left < right
            }
            let order = lhs.name.compare(rhs.name, locale: locale)
            return order == .orderedSame ? lhs.id.uuidString < rhs.id.uuidString : order == .orderedAscending
        }
    }

    /// Sums the estimates of the active and on-hold plans exactly, with no conversion. With no estimate at all,
    /// the total is zero in the reporting currency.
    public static func summary(_ plans: [NativePlan], reporting: Currency?) -> Summary {
        let counted = plans.filter { $0.status == .active || $0.status == .onHold }
        let estimates = counted.compactMap(\.estimate)
        let missing = estimates.count < counted.count
        guard let first = estimates.first else {
            return .init(
                count: counted.count, estimated: reporting.map { Money(ExactDecimal(integer: 0), currency: $0) },
                partial: missing)
        }
        guard estimates.allSatisfy({ $0.currency == first.currency }),
            let total = try? estimates.dropFirst().reduce(first, { try $0.adding($1) })
        else { return .init(count: counted.count, estimated: nil, partial: true) }
        return .init(count: counted.count, estimated: total, partial: missing)
    }

    /// NFKC, then lowercase in the locale: full-width and composed forms match, accents stay distinct.
    static func fold(_ text: String, locale: Locale) -> String {
        text.precomposedStringWithCompatibilityMapping.lowercased(with: locale)
    }
}
