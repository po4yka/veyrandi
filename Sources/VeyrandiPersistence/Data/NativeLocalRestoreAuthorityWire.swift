import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeLocalRegistryBasisWire: Codable {
    let storeID: UUID
    let principal: UUID
    let revision: UInt64
    init(_ value: NativeLocalRegistryBasis) {
        storeID = value.storeID; principal = value.principal.rawValue; revision = value.revision.rawValue
    }
    func value() -> NativeLocalRegistryBasis {
        .init(storeID: storeID, principal: .init(principal), revision: .init(revision))
    }
}

struct NativeLocalRestoreAuthorityWire: Codable {
    let kind: String
    let book: LedgerWireCalculationBasis?
    let registry: NativeLocalRegistryBasisWire?
    init(_ value: NativeLocalRestoreAuthority) {
        switch value {
        case .selectedBook(let source): kind = "selectedBook"; book = .init(source); registry = nil
        case .emptyRegistry(let basis): kind = "emptyRegistry"; book = nil; registry = .init(basis)
        case .unopenedBook(let basis): kind = "unopenedBook"; book = nil; registry = .init(basis)
        }
    }
    func value() throws -> NativeLocalRestoreAuthority {
        switch (kind, book, registry) {
        case ("selectedBook", .some(let source), nil): .selectedBook(try source.value())
        case ("emptyRegistry", nil, .some(let basis)): .emptyRegistry(basis.value())
        case ("unopenedBook", nil, .some(let basis)): .unopenedBook(basis.value())
        default: throw LedgerPersistenceError.invalidArchive
        }
    }
}
