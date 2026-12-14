import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
@Suite("Accepted shell space privacy")
struct NativeAcceptedSpaceLabelTests {
    @Test("Real restored registry names stay private with exact full-registry ordinals")
    func restoredNamesKeepIdentityAndMoney() async throws {
        let fixture = try await AcceptedSpaceFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let initial = try await fixture.registry.read()
        let personal = ShellState(
            space: try .accepted(registry: initial, source: fixture.source, locale: .init(identifier: "en_US")),
            now: Date())
        personal.setAmountsHidden(true)
        #expect(personal.space.name == "Personal")
        personal.refreshSpace(locale: .init(identifier: "ru_RU"))
        #expect(personal.space.name == "Личное")
        #expect(personal.space.monogram == "Л")
        let first = try await fixture.restore()
        let firstRead = try await fixture.read(first.registry)
        let selection = try await fixture.registry.prepareSelection(
            spaceID: fixture.source.basis.spaceID, source: firstRead.basis)
        _ = try await fixture.registry.select(selection, at: Date())
        let second = try await fixture.restore()
        let read = try await fixture.read(second.registry)
        let space = try ShellSpace.accepted(registry: second.registry, source: read, locale: .init(identifier: "en_US"))
        let shell = ShellState(space: space, now: Date())
        shell.open(.analytics(.askAI)); shell.present(.add, from: "shell.toolbar.add"); shell.setAmountsHidden(true)
        #expect(shell.space.name == "Local space 3")
        #expect(shell.space.monogram == "3")
        #expect(shell.path(for: .analytics) == [.analytics(.askAI)])
        #expect(shell.sheet == .add)
        #expect(shell.capturedSpace.name == fixture.name)
        shell.refreshSpace(locale: .init(identifier: "ru_RU"))
        #expect(shell.space.name == "Локальное пространство 3")
        #expect(shell.capturedSpace.name == fixture.name)
        #expect(shell.path(for: .analytics) == [.analytics(.askAI)])
        #expect(shell.sheet == .add)
        shell.setAmountsHidden(false)
        #expect(shell.space.name == fixture.name)
        #expect(shell.space.monogram == "€")
        let reopened = try await fixture.registry.read()
        #expect(reopened == second.registry)
        let russian = ShellState(
            space: try .accepted(registry: reopened, source: read, locale: .init(identifier: "ru_RU")), now: Date())
        russian.setAmountsHidden(true)
        #expect(russian.space.name == "Локальное пространство 3")
        #expect(russian.space.monogram == "3")
        let balance = try read.ledger.balance(
            for: .init(spaceID: read.basis.spaceID, id: read.ledger.units[0].id), asOf: fixture.day)
        let amount = try Money("500", currency: .eur)
        #expect(balance.basis == .anchored(amount))
        #expect(try await fixture.store.read(spaceID: fixture.source.basis.spaceID) == fixture.source)
    }

    @Test("Foreign selected space, store and principal cannot publish a saved name")
    func mismatchedAuthorityCannotPresent() async throws {
        let fixture = try await AcceptedSpaceFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let accepted = try await fixture.restore()
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ShellSpace.accepted(registry: accepted.registry, source: fixture.source, locale: .current)
        }
        let read = try await fixture.read(accepted.registry)
        let bases = [
            try CalculationReadBasis(
                spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: UUID(),
                storeGeneration: read.basis.storeGeneration, accessRevision: read.basis.accessRevision),
            try CalculationReadBasis(
                spaceID: read.basis.spaceID, principal: .init(), storeID: read.basis.storeID,
                storeGeneration: read.basis.storeGeneration, accessRevision: read.basis.accessRevision),
        ]
        for basis in bases {
            let forged = try FinancialEngineRead(ledger: read.ledger, basis: basis)
            #expect(throws: DomainValidationError.scopeMismatch) {
                try ShellSpace.accepted(registry: accepted.registry, source: forged, locale: .current)
            }
        }
    }
}

private struct AcceptedSpaceFixture {
    let root: URL
    let owner: LocalIdentity
    let store: SwiftDataLedgerRepository
    let source: FinancialEngineRead
    let registry: SwiftDataLocalDataRegistry
    let day: FinancialDate
    let name = "€500 household private"
    func read(_ registry: NativeLocalRegistryRead) async throws -> FinancialEngineRead {
        let descriptor = try #require(registry.books.first { $0.spaceID == registry.selectedSpaceID })
        return try await SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: root), spaceID: descriptor.spaceID, localOwner: owner, clock: Date.init
        ).read(spaceID: descriptor.spaceID)
    }
    func restore() async throws -> NativeLocalRestoreAcceptance {
        let snapshot = try NativeDataBookSnapshot(
            source: source, connectors: .init(basis: source.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: source))))
        let preferences = try NativeDataPersonalPreferences(
            entry: .init(), currency: .init(reportingCurrency: .eur), notifications: .fresh(),
            presentation: .init(appearance: .init(), interface: .init(), deviceAuthenticationEnabled: false))
        let archive = try NativeDataArchive(
            capturedAt: Date(), books: [snapshot], preferences: preferences,
            evidence: .init(protectedRestores: [], deliveryHistory: []))
        let current = try await registry.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: current, authority: .selectedBook(source.basis), names: [name])
        return try await registry.restore(review, at: Date())
    }
    static func make() async throws -> Self {
        let root = FileManager.default.temporaryDirectory.appending(
            path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let owner = try LocalIdentity(displayName: "Synthetic space owner")
        let space = SpaceID(); let date = Date()
        let metadata = try RecordMetadata(spaceID: space, createdAt: date)
        let account = try Account(metadata: metadata, name: "Synthetic cash", type: .cash)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("500", currency: .eur), date: day)
        let url = root.appending(path: "ledger.sqlite")
        let store = try SwiftDataLedgerRepository(storeURL: url, spaceID: space, localOwner: owner, clock: Date.init)
        let before = try await store.read(spaceID: space)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic space setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        let accepted = try await store.commit(command, expectedBasis: before.basis, at: date)
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: space, owner: owner)
        _ = try await registry.read()
        return .init(root: root, owner: owner, store: store, source: accepted.read, registry: registry, day: day)
    }
}
