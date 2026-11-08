import Foundation
import VeyrandiCore

struct LedgerWireNoncashPosition: Codable {
    struct Valuation: Codable {
        let id: UUID
        let date: LedgerWireDay
        let value: LedgerWireMoney
        let source: String
        let recorded: Date
        init(_ value: NoncashValuation) {
            id = value.id; date = .init(value.date); self.value = .init(value.value); source = value.source
            recorded = value.recordedAt
        }
        func decoded() throws -> NoncashValuation {
            try .init(id: id, date: date.value(), value: value.value(), source: source, recordedAt: recorded)
        }
    }
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String
    let direction: String
    let ownership: String
    let freshness: Int
    let included: Bool
    let identity: String?
    let note: String?
    let valuations: [Valuation]
    let archived: LedgerWireDay?
    init(_ value: NoncashPosition) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.definition.name
        direction = value.definition.direction.rawValue; ownership = value.definition.ownership.canonicalString
        freshness = value.definition.freshnessDays; included = value.definition.includedInNetWorth
        identity = value.definition.economicIdentity; note = value.definition.note
        valuations = value.valuations.map(Valuation.init); archived = value.archivedOn.map(LedgerWireDay.init)
    }
    func value() throws -> NoncashPosition {
        guard let direction = NoncashDirection(rawValue: direction) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), metadata: metadata.value(),
            definition: .init(
                name: name, direction: direction, ownership: .init(ownership), freshnessDays: freshness,
                includedInNetWorth: included, economicIdentity: identity, note: note),
            valuations: valuations.map { try $0.decoded() }, archivedOn: archived?.value())
    }
}
