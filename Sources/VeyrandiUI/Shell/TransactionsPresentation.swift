import Foundation
public import VeyrandiCore

/// The presentation state of the Transactions root. The shell owns it, so a rebuild of the tab content keeps it.
/// A relaunch starts with an empty query, no selection and no recent searches: search words stay out of storage.
public struct TransactionsPresentation: Hashable, Sendable {
    public var query = NativeTransactionQuery()
    /// The month of the record list; nil is the current month.
    var month: Date?

    /// The month of the record list, or the month of today; the example book sets today.
    func monthDate(referenceDate: Date?) -> Date { month ?? referenceDate ?? Date() }
    public var isSearchPresented = false
    public var selecting = false
    public var selected: Set<EntityID<LedgerEvent>> = []
    /// The first record row of the current results: the record that the detail pane opens on.
    public var firstRecord: EntityID<LedgerEvent>?
    private var recents: [SpaceID: [String]] = [:]

    public init() {}

    public func recentSearches(space: SpaceID, amountsHidden: Bool) -> [String] {
        (recents[space] ?? []).filter { !(amountsHidden && NativeTransactionQuery.isAmountText($0)) }
    }

    /// Hidden mode keeps no amount query.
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
