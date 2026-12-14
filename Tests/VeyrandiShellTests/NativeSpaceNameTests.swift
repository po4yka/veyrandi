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

    @Test func destinationsUseTheSameRegistryOrderForTheCurrentAndRestoredBooks() throws {
        let current = try book("Owner", .current(ledgerFilename: "ledger.sqlite"))
        let restored = try book("Archive", .restored(directoryID: UUID()))
        let labels = try NativeLocalBookLabels(fullRegistryBooks: [restored, current])
        #expect(labels.destinationName(for: current, hidden: false, locale: english) == "Personal")
        #expect(labels.destinationName(for: restored, hidden: false, locale: english) == "Archive")
        #expect(labels.destinationName(for: current, hidden: true, locale: english) == "Local space 2")
        #expect(labels.destinationName(for: restored, hidden: true, locale: english) == "Local space 1")
    }

    @Test func aBookWithoutALabelIsUnavailable() throws {
        let restored = try book("Archive", .restored(directoryID: UUID()))
        let other = try book("Other", .restored(directoryID: UUID()))
        let labels = try NativeLocalBookLabels(fullRegistryBooks: [other])
        #expect(labels.destinationName(for: restored, hidden: false, locale: english) == nil)
        #expect(NativeLocalBookLabels.spaceName(restored, labels: nil, hidden: false, locale: english) == "Unavailable")
        #expect(
            NativeLocalBookLabels.spaceName(restored, labels: labels, hidden: false, locale: english)
                == "Unavailable")
    }
}
