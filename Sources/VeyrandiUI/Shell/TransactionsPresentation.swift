public import VeyrandiCore

/// The presentation state of the Transactions root. The shell owns it, so a rebuild of the tab content keeps it.
/// A relaunch starts with an empty query and no selection.
public struct TransactionsPresentation: Hashable, Sendable {
    public var query = NativeTransactionQuery()
    public var isSearchPresented = false
    public var selecting = false
    public var selected: Set<EntityID<LedgerEvent>> = []

    public init() {}
}
