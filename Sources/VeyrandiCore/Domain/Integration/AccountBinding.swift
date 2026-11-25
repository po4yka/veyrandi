public struct ExternalAccountBinding: Hashable, DomainEntity {
    public static let stableTag = "ExternalAccountBinding"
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

    public static func requireUnique(_ bindings: [ExternalAccountBinding]) throws {
        var seen = Set<ExternalAccountIdentity>()
        for binding in bindings where binding.metadata.state == .active {
            guard seen.insert(binding.source).inserted else { throw DomainValidationError.duplicateIdentity }
        }
    }
}
