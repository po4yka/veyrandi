public import Foundation
public import VeyrandiCore

public enum NativePlanDiscoveryError: Error, Hashable, Sendable {
    case endBeforeStart
}

public enum NativePlanDiscovery {
    public enum View: String, Hashable, Sendable, CaseIterable {
        case all, purchases, expenses, waiting

        public func contains(_ kind: PlanKind) -> Bool {
            switch self {
            case .all: true
            case .purchases, .waiting: kind == .purchase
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

    public static func plans(
        _ book: NativeLifeBook, view: View, search: String, filters: Filters, locale: Locale
    ) -> [NativePlan] {
        do {
            try filters.validate()
        } catch {
            return []
        }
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

    static func fold(_ text: String, locale: Locale) -> String {
        text.precomposedStringWithCompatibilityMapping.lowercased(with: locale)
    }
}
