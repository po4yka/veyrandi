public import Foundation
public import VeyrandiCore

/// A page that the Overview stack can show below its root. A route names its subject by a day, a kind, or an
/// identifier, never by a calculated result. The pushed page reads the current Overview result and resolves the
/// subject itself, so a recalculation refreshes the page instead of popping it.
public enum OverviewRoute: Hashable, Codable, Sendable {
    /// The part of the Overview result that holds the days or categories of a page.
    public enum Scope: String, Hashable, Codable, Sendable {
        case month
        case week
    }

    /// One side of the cash flow.
    public enum FlowKind: String, Hashable, Codable, Sendable {
        case income
        case expense
    }

    /// Names one category row of a scope. The "Other" row has no category identifier.
    public struct CategorySelector: Hashable, Codable, Sendable {
        public let categoryID: UUID?
        public let isOther: Bool
        public let scope: Scope

        public init(categoryID: UUID?, isOther: Bool, scope: Scope) {
            self.categoryID = categoryID
            self.isOther = isOther
            self.scope = scope
        }
    }

    case cashFlowDetail
    case flowList
    case days(Scope)
    case dayRecords(FinancialDate)
    case periodRecords
    case flowRecords(FlowKind)
    case categoryRecords(CategorySelector)
    case categories(Scope)
    case upcoming
    case capitalHistory
    /// The detail of the Net worth snapshot of one day. The day is a month end or today.
    case capitalSnapshot(FinancialDate)
    case positions(liabilities: Bool)
    case unavailableValues
    case trips
    case trip(tripID: UUID)
    case workInsight
    case emptyOwner(DashboardBlockKind)
}
