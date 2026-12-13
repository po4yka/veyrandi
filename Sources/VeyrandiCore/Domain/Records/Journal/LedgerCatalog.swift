public struct LedgerCatalog: Hashable, Sendable {
    public let categories: [Category]
    public let counterparties: [Counterparty]
    public let tags: [Tag]
    public let rules: [ClassificationRule]
    public let templates: [EntryTemplate]
    public let places: [Place]

    public init(
        categories: [Category] = [], counterparties: [Counterparty] = [], tags: [Tag] = [],
        rules: [ClassificationRule] = [], templates: [EntryTemplate] = [], places: [Place] = []
    ) {
        self.categories = categories
        self.counterparties = counterparties
        self.tags = tags
        self.rules = rules
        self.templates = templates
        self.places = places
    }
}
