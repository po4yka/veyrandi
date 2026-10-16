public struct NativeDataLocalInputs: Hashable, Sendable {
    public let cancelledCommands: [NativeCancelledLedgerCommand]
    public let overview: NativeOverviewState
    public init(cancelledCommands: [NativeCancelledLedgerCommand], overview: NativeOverviewState) {
        self.cancelledCommands = cancelledCommands; self.overview = overview
    }
}

public struct NativeDataLocalInputStores: Sendable {
    public let cancellations: any NativeCancelledLedgerCommandReading
    public let overview: any NativeOverviewStore
    public init(cancellations: any NativeCancelledLedgerCommandReading, overview: any NativeOverviewStore) {
        self.cancellations = cancellations; self.overview = overview
    }
}
