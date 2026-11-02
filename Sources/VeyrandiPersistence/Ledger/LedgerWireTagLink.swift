import VeyrandiCore

struct LedgerWireTagLink: Codable {
    enum Target: Codable { case event(LedgerWireReference), component(LedgerWireReference), split(LedgerWireReference) }
    let target: Target
    let tag: LedgerWireReference
    init(_ value: TagLink) {
        tag = .init(value.tag)
        switch value.target {
        case .event(let reference): target = .event(.init(reference))
        case .component(let reference): target = .component(.init(reference))
        case .split(let reference): target = .split(.init(reference))
        }
    }
    func value() throws -> TagLink {
        let destination: ClassificationTarget
        switch target {
        case .event(let reference): destination = .event(reference.value())
        case .component(let reference): destination = .component(reference.value())
        case .split(let reference): destination = .split(reference.value())
        }
        return try .init(target: destination, tag: tag.value())
    }
}
