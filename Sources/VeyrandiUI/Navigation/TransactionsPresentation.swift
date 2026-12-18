public import Foundation
import VeyrandiApplication
public import VeyrandiCore

public struct TransactionsPresentation: Hashable, Sendable {
    public var query = NativeTransactionQuery()
    var month: Date?

    func monthDate(referenceDate: Date) -> Date { month ?? referenceDate }

    mutating func selectDay(_ day: FinancialDate) {
        month = NativeStoryMonth(containing: day).displayDate(in: .current)
        query.remove(.date)
        query.day = day
    }

    public mutating func selectMonth(_ date: Date) {
        month = date
        query.remove(.day)
        query.remove(.date)
    }

    public var isSearchPresented = false
    public var selecting = false
    public var selected: Set<EntityID<LedgerEvent>> = []
    public var firstRecord: EntityID<LedgerEvent>?
    private var firstRecordQuery: NativeTransactionQuery?
    private var recents: [SpaceID: [String]] = [:]

    mutating func publishFirstRecord(_ id: EntityID<LedgerEvent>?, for query: NativeTransactionQuery? = nil) {
        firstRecord = id
        firstRecordQuery = id == nil ? nil : query
    }

    func waitsForFirstRecord(in month: FinancialDateRange?) -> Bool {
        guard firstRecord != nil, let firstRecordQuery else { return false }
        return firstRecordQuery != query.scoped(to: month, searching: isSearchPresented)
    }

    public init() {}

    public func recentSearches(space: SpaceID, amountsHidden: Bool) -> [String] {
        (recents[space] ?? []).filter { !(amountsHidden && NativeTransactionQuery.isAmountText($0)) }
    }

    public mutating func rememberSearch(_ text: String, space: SpaceID, amountsHidden: Bool) {
        let term = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty, !(amountsHidden && NativeTransactionQuery.isAmountText(term)) else { return }
        let others = (recents[space] ?? []).filter { $0.caseInsensitiveCompare(term) != .orderedSame }
        recents[space] = Array(([term] + others).prefix(5))
    }

    public mutating func removeRecentSearch(_ text: String, space: SpaceID) {
        recents[space]?.removeAll { $0 == text }
    }

    public mutating func clearRecentSearches(space: SpaceID) { recents[space] = nil }
}
