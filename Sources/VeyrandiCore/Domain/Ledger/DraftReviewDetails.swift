public struct DraftAssociations: Hashable, Sendable {
    public let counterparty: ScopedReference<Counterparty>?
    public let tags: Set<ScopedReference<Tag>>
    public let attachments: Set<ScopedReference<Attachment>>
    public let contexts: Set<ScopedReference<Context>>
    public let place: ScopedReference<Place>?

    public init(
        counterparty: ScopedReference<Counterparty>? = nil, tags: Set<ScopedReference<Tag>> = [],
        attachments: Set<ScopedReference<Attachment>> = [], contexts: Set<ScopedReference<Context>> = [],
        place: ScopedReference<Place>? = nil
    ) {
        self.counterparty = counterparty
        self.tags = tags
        self.attachments = attachments
        self.contexts = contexts
        self.place = place
    }

    public func require(spaceID: SpaceID) throws {
        try counterparty?.require(spaceID: spaceID)
        for tag in tags { try tag.require(spaceID: spaceID) }
        for attachment in attachments { try attachment.require(spaceID: spaceID) }
        for context in contexts { try context.require(spaceID: spaceID) }
        try place?.require(spaceID: spaceID)
    }
}

public struct DraftReviewDetails: Hashable, Sendable {
    public let note: String?
    public let excludedFromReports: Bool
    public let associations: DraftAssociations
    public init(
        note: String? = nil, excludedFromReports: Bool = false, associations: DraftAssociations = .init()
    ) {
        self.note = note
        self.excludedFromReports = excludedFromReports
        self.associations = associations
    }

    /// The annotations of the event accepted from this review. The note and the place are copied. Report exclusion is
    /// on when this review or the matched rule action sets it, so an explicit exclusion wins and nothing can switch it
    /// off.
    public func annotations(
        applying rule: RuleAction? = nil, conversionRates: [ExchangeRateBasis] = [],
        transferTopology: TransferTopology = .local
    ) -> LedgerEventAnnotations {
        LedgerEventAnnotations(
            note: note, conversionRates: conversionRates, transferTopology: transferTopology,
            excludedFromReports: excludedFromReports || rule?.excludedFromReports == true, place: associations.place)
    }
}

public struct DraftReview: Hashable, Sendable {
    public let source: ScopedReference<SourceEvidence>?
    public let state: DraftState
    public let details: DraftReviewDetails
    public init(
        source: ScopedReference<SourceEvidence>? = nil, state: DraftState = .editing,
        details: DraftReviewDetails = .init()
    ) {
        self.source = source
        self.state = state
        self.details = details
    }
}
