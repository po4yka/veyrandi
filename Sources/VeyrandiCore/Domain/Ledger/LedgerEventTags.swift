extension LedgerEvent {
    public var eventTags: Set<ScopedReference<Tag>> {
        Set(
            content.tagLinks.compactMap { link in
                if case .event(let reference) = link.target, reference.id == id { link.tag } else { nil }
            })
    }

    func validateTagLinks() throws {
        for link in content.tagLinks {
            try link.tag.require(spaceID: metadata.spaceID)
            let valid: Bool
            switch link.target {
            case .event(let reference): valid = reference.spaceID == metadata.spaceID && reference.id == id
            case .component(let reference):
                valid = reference.spaceID == metadata.spaceID && components.contains { $0.id == reference.id }
            case .split(let reference):
                valid =
                    reference.spaceID == metadata.spaceID && content.classifications.contains { $0.id == reference.id }
            }
            guard valid else { throw DomainValidationError.missingReference("tag target") }
        }
        try TagLink.validateUnique(content.tagLinks, events: [self])
    }
}

extension LedgerBook {
    func validateEventTags() throws {
        let tags = Dictionary(uniqueKeysWithValues: catalog.tags.map { ($0.id, $0) })
        for event in events {
            for link in event.content.tagLinks {
                guard let tag = tags[link.tag.id] else { throw DomainValidationError.missingReference("event tag") }
                if event.metadata.state.hasFinancialEffect, !tag.metadata.state.hasFinancialEffect {
                    throw DomainValidationError.invalidState("removed event tag")
                }
            }
        }
    }
}
