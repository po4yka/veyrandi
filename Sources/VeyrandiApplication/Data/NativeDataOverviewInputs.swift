public struct NativeDataLocalInputs: Hashable, Sendable {
    public let cancelledCommands: [NativeCancelledLedgerCommand]
    public let overview: NativeOverviewState
    /// The purchase decisions of the book: waits, answers, commitments, challenges, and Wallet drafts.
    public let purchases: NativePurchaseBook
    /// The life tools of the book: shopping lists, weekend windows, businesses, and plans.
    public let life: NativeLifeBook
    public init(
        cancelledCommands: [NativeCancelledLedgerCommand], overview: NativeOverviewState,
        purchases: NativePurchaseBook = .init(), life: NativeLifeBook = .empty
    ) {
        self.cancelledCommands = cancelledCommands; self.overview = overview; self.purchases = purchases
        self.life = life
    }
}

public struct NativeDataLocalInputStores: Sendable {
    public let cancellations: any NativeCancelledLedgerCommandReading
    public let overview: any NativeOverviewStore
    public let purchases: (any NativePurchaseDecisionStore)?
    public let life: (any NativeLifeBookStore)?
    public let attachments: (any NativeAttachmentArchiveReading)?
    public init(
        cancellations: any NativeCancelledLedgerCommandReading, overview: any NativeOverviewStore,
        purchases: (any NativePurchaseDecisionStore)? = nil, life: (any NativeLifeBookStore)? = nil,
        attachments: (any NativeAttachmentArchiveReading)? = nil
    ) {
        self.cancellations = cancellations; self.overview = overview; self.purchases = purchases; self.life = life
        self.attachments = attachments
    }
}
