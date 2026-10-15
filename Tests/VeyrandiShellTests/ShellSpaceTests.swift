import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Shell space")
struct ShellSpaceTests {
    @Test(
        "The monogram is the first character of the name, with no change of case",
        arguments: [
            ("Personal", "P"),
            ("Личное", "Л"),
            ("home", "h"),
            ("Éva", "É"),
            ("E\u{0301}va", "E\u{0301}"),
        ]
    )
    func monogram(name: String, expected: String) throws {
        #expect(try acceptedShellSpace(name: name).monogram == expected)
    }

    @Test("An empty saved space name is rejected by the accepted descriptor boundary")
    func emptyNameRejects() {
        #expect(throws: DomainValidationError.self) { try acceptedShellSpace(name: "") }
    }

    @Test("Missing and duplicate accepted identities cannot publish presentation")
    func missingAndDuplicateIdentities() throws {
        let fixture = try AcceptedShellPresentationFixture(name: "Synthetic private")
        let empty = try NativeLocalRegistryRead(basis: fixture.registry.basis, books: [], selectedSpaceID: nil)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ShellSpace.accepted(registry: empty, source: fixture.source, locale: .current)
        }
        #expect(throws: DomainValidationError.self) {
            try NativeLocalRegistryRead(
                basis: fixture.registry.basis, books: fixture.registry.books + fixture.registry.books,
                selectedSpaceID: fixture.source.basis.spaceID)
        }
    }

    @Test(
        "The personal space takes its name from the catalog for the locale",
        arguments: [(englishLocale, "Personal"), (russianLocale, "Личное")]
    )
    func personalName(locale: Locale, expected: String) {
        #expect(ShellSpace.personal(locale: locale).name == expected)
    }
}

func acceptedShellSpace(name: String) throws -> ShellSpace {
    let fixture = try AcceptedShellPresentationFixture(name: name)
    return try .accepted(registry: fixture.registry, source: fixture.source, locale: .init(identifier: "en_US"))
}

private struct AcceptedShellPresentationFixture {
    let registry: NativeLocalRegistryRead
    let source: FinancialEngineRead
    init(name: String) throws {
        let space = SpaceID(), owner = EntityID<LocalIdentity>(), storeID = UUID()
        let book = try LedgerBook(spaceID: space)
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner, storeID: storeID, storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
        source = try FinancialEngineRead(ledger: book, basis: basis)
        let descriptor = try NativeLocalBook(
            spaceID: space, storeID: storeID, name: name, location: .restored(directoryID: UUID()))
        registry = try .init(
            basis: .init(storeID: UUID(), principal: owner, revision: .initial), books: [descriptor],
            selectedSpaceID: space)
    }
}
