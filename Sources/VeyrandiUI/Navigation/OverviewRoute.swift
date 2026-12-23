public import Foundation
public import VeyrandiCore

public enum OverviewRoute: Hashable, Codable, Sendable {
    public enum Scope: String, Hashable, Codable, Sendable {
        case month
        case week
    }

    public enum FlowKind: String, Hashable, Codable, Sendable {
        case income
        case expense
    }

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
    case capitalSnapshot(FinancialDate)
    case positions(liabilities: Bool)
    case unavailableValues
    case monthChange
    case monthChangeRecords(categoryID: UUID?)
    case trips
    case trip(tripID: UUID)
    case workInsight
    case emptyOwner(DashboardBlockKind)
}
