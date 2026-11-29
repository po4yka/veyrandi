import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Space names")
struct NativeSpaceNameTests {
    private let english = Locale(identifier: "en")

    private func book(_ name: String, _ location: NativeLocalBookLocation) throws -> NativeLocalBook {
        try NativeLocalBook(spaceID: SpaceID(), storeID: UUID(), name: name, location: location)
    }

    @Test func theCurrentBookIsPersonalAndAListedBookShowsItsLabel() throws {
        let current = try book("Home", .current(ledgerFilename: "ledger.sqlite"))
        let restored = try book("Archive", .restored(directoryID: UUID()))
        let labels = try NativeLocalBookLabels(fullRegistryBooks: [current, restored])
        #expect(
            NativeLocalBookLabels.spaceName(current, labels: labels, hidden: false, locale: english) == "Personal")
        #expect(
            NativeLocalBookLabels.spaceName(restored, labels: labels, hidden: false, locale: english) == "Archive")
        let hidden = NativeLocalBookLabels.spaceName(restored, labels: labels, hidden: true, locale: english)
        #expect(hidden != "Archive")
        #expect(hidden == (try labels.label(for: restored, hidden: true, locale: english)))
    }

    @Test func aBookWithoutALabelIsUnavailable() throws {
        let restored = try book("Archive", .restored(directoryID: UUID()))
        let other = try book("Other", .restored(directoryID: UUID()))
        let labels = try NativeLocalBookLabels(fullRegistryBooks: [other])
        #expect(NativeLocalBookLabels.spaceName(restored, labels: nil, hidden: false, locale: english) == "Unavailable")
        #expect(
            NativeLocalBookLabels.spaceName(restored, labels: labels, hidden: false, locale: english)
                == "Unavailable")
    }
}
