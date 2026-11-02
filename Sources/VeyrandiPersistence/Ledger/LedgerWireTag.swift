import Foundation
import VeyrandiCore

struct LedgerWireTag: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let name: String

    init(_ value: Tag) {
        id = value.id.rawValue; metadata = .init(value.metadata); name = value.name
    }

    func value() throws -> Tag {
        try .init(id: .init(id), metadata: metadata.value(), name: name)
    }
}
