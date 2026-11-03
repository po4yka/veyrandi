public struct NativeDataLocalInputs: Hashable, Sendable {
    public let cancelledCommands: [NativeCancelledLedgerCommand]
    public let overview: NativeOverviewState
    /// The purchase decisions of the book: waits, answers, commitments, challenges, and Wallet drafts.
    public let purchases: NativePurchaseBook
    public init(
        cancelledCommands: [NativeCancelledLedgerCommand], overview: NativeOverviewState,
        purchases: NativePurchaseBook = .init()
    ) {
        self.cancelledCommands = cancelledCommands; self.overview = overview; self.purchases = purchases
    }
}

public struct NativeDataLocalInputStores: Sendable {
    public let cancellations: any NativeCancelledLedgerCommandReading
    public let overview: any NativeOverviewStore
    public let purchases: (any NativePurchaseDecisionStore)?
    public init(
        cancellations: any NativeCancelledLedgerCommandReading, overview: any NativeOverviewStore,
        purchases: (any NativePurchaseDecisionStore)? = nil
    ) {
        self.cancellations = cancellations; self.overview = overview; self.purchases = purchases
    }
}
