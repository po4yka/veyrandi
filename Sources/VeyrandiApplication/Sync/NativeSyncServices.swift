public struct NativeSyncServices: Sendable {
    static let keySaveLimit = 3

    let ledger: (any NativeSyncLedger)?
    let transport: any NativeSyncTransport
    let crypto: any NativeSyncCrypto
    let keys: any NativeSyncKeyStore
    let related: (any NativeRelatedSync)?
    let state: any NativeSyncStateStore
    let access: (any NativeSyncAccessPreparing)?
    let device: NativeSyncDeviceIdentity

    public init(
        ledger: (any NativeSyncLedger)?, transport: any NativeSyncTransport, crypto: any NativeSyncCrypto,
        keys: any NativeSyncKeyStore, state: any NativeSyncStateStore,
        related: (any NativeRelatedSync)? = nil,
        access: (any NativeSyncAccessPreparing)? = nil, device: NativeSyncDeviceIdentity = .init()
    ) {
        self.device = device
        self.ledger = ledger
        self.transport = transport
        self.crypto = crypto
        self.keys = keys
        self.related = related
        self.state = state
        self.access = access
    }
}
