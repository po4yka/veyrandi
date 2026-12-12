import Foundation
import VeyrandiCore

enum NativeEntryTagPreparation {
    static func links(
        _ draft: NativeEntryDraft, components: [EventComponent], splits: [ClassificationSplit], book: LedgerBook
    ) throws -> [TagLink] {
        let context = draft.original ?? draft.repeatedEvent
        var links = try draft.tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map {
            try TagLink(target: .event(.init(spaceID: draft.spaceID, id: draft.eventID)), tag: $0)
        }
        for link in context?.content.tagLinks ?? [] where !draft.tags.contains(link.tag) {
            let target: ClassificationTarget
            switch link.target {
            case .event: continue
            case .component(let reference):
                let purpose = context?.components.first { $0.id == reference.id }?.purpose
                guard let component = NativeEntryPreparation.matchingComponent(for: purpose, in: components) else {
                    throw DomainValidationError.invalidState("review tagged component")
                }
                target = .component(.init(spaceID: draft.spaceID, id: component.id))
            case .split:
                guard let split = splits.first else {
                    throw DomainValidationError.invalidState("review tagged classification")
                }
                target = .split(.init(spaceID: draft.spaceID, id: split.id))
            }
            links.append(try TagLink(target: target, tag: link.tag))
        }
        let retained = Set(draft.original?.content.tagLinks.map(\.tag) ?? [])
        for link in links {
            try link.tag.require(spaceID: book.spaceID)
            guard let tag = book.catalog.tags.first(where: { $0.id == link.tag.id }),
                tag.metadata.state.isActive || (retained.contains(link.tag) && tag.metadata.state.hasFinancialEffect)
            else { throw DomainValidationError.invalidState("unavailable entry tag") }
        }
        return links
    }
}
