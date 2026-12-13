public protocol NativeAutomationRequests: Sendable {
    func pending() -> [NativeAutomationEntryRequest]
    func add(_ request: NativeAutomationEntryRequest) throws
    func remove(_ done: [NativeAutomationEntryRequest]) throws
}
