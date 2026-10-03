public struct ExternalAccountBinding: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let source: ExternalAccountIdentity
    public let account: ScopedReference<Account>

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        source: ExternalAccountIdentity, account: ScopedReference<Account>
    ) throws {
        try account.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.source = source
        self.account = account
    }
}
