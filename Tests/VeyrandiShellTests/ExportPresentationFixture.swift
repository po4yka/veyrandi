import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

struct ExportPresentationFixture {
    let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    var access: NativeSpaceAccessDisk { .init(root: root) }
    let book: NativeLocalBook
    let registry: ExportPresentationRegistry
    let repository: ExportPresentationRepository
    let archive: NativeDataArchive
    let captureCalls = ExportCaptureCalls()
    let deliveryStore = ExportPresentationDeliveryStore()
    init(owner: EntityID<LocalIdentity> = .init()) throws {
        let space = SpaceID()
        let basis = try CalculationReadBasis(
            spaceID: space, principal: owner, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial))
        let read = try FinancialEngineRead(ledger: .init(spaceID: space), basis: basis)
        repository = ExportPresentationRepository(read: read)
        book = try .init(
            spaceID: space, storeID: basis.storeID, name: "Synthetic export source",
            location: .current(ledgerFilename: "ledger.sqlite"))
        registry = try .init(book: book, owner: owner)
        let snapshot = try NativeDataBookSnapshot(
            source: read,
            connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
        archive = try .init(
            capturedAt: Date(), books: [snapshot],
            preferences: .init(
                entry: .init(), currency: .init(), notifications: .fresh(),
                presentation: .init(appearance: .init(), interface: .init(), deviceAuthenticationEnabled: false)),
            evidence: .init(protectedRestores: [], deliveryHistory: []))
    }
    func source(spaceID: SpaceID? = nil) -> NativeDataSnapshotBookSource {
        let stores = ExportEmptyInputs()
        return NativeDataSnapshotBookSource(
            spaceID: spaceID ?? book.spaceID, repository: repository,
            connectors: ExportEmptyConnectorProvenance(repository: repository),
            inputs: .init(
                entry: stores, planning: stores, analysis: stores, reviews: stores,
                local: .init(cancellations: stores, overview: ExportEmptyOverviewStore())))
    }
    @MainActor func session(
        verification: any NativeDataDeliveryVerifying = ExportControlledVerification(),
        mayDisclose: @escaping @MainActor () -> Bool = { true }, captureFailure: (any Error & Sendable)? = nil
    ) -> NativeDataExportSession {
        let source = source()
        return .init(
            registry: registry, access: access, source: { _ in source },
            services: .init(
                preparation: .init(
                    encoder: ExportControlledEncoder(archive: archive), protection: ExportControlledProtection(),
                    recordCSV: ExportControlledCSV()),
                verification: verification, deliveryStore: deliveryStore),
            capture: { _, _, _ in
                await captureCalls.increment()
                if let captureFailure { throw captureFailure }
                return archive
            }, now: Date.init, mayDisclose: mayDisclose)
    }
}

actor ExportCaptureCalls {
    private var count = 0
    func increment() { count += 1 }
    func read() -> Int { count }
}
actor ExportPresentationRepository: LedgerRepository {
    private var value: FinancialEngineRead
    private(set) var commits = 0
    private var nextRead: (@Sendable () async -> Void)?
    init(read: FinancialEngineRead) { value = read }
    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        if let action = nextRead { nextRead = nil; await action() }
        return value
    }
    func onNextRead(_ action: @escaping @Sendable () async -> Void) { nextRead = action }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        commits += 1; throw ExportPresentationFailure.unavailable
    }
    func changeAccess() throws {
        let old = value.basis
        let basis = try CalculationReadBasis(
            spaceID: old.spaceID, principal: old.principal, storeID: old.storeID,
            storeGeneration: old.storeGeneration,
            accessRevision: .init(spaceID: old.spaceID, generation: old.accessRevision.generation.advanced()))
        value = try .init(ledger: value.ledger, basis: basis)
    }
    func advanceGeneration() throws {
        let old = value.basis
        let instant = Date()
        let account = try Account(
            metadata: .init(spaceID: old.spaceID, createdAt: instant), name: "Synthetic later account", type: .bank)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: UUID().uuidString), operations: [.account(account)], authorDeviceID: UUID())
        let applied = try value.ledger.applying(command, at: instant)
        value = try .init(
            ledger: applied.book,
            basis: .init(
                spaceID: old.spaceID, principal: old.principal,
                storeID: old.storeID, storeGeneration: applied.book.generation, accessRevision: old.accessRevision))
    }

}

struct ExportControlledEncoder: NativeDataArchiveEncoding {
    let archive: NativeDataArchive
    func encode(_ archive: NativeDataArchive) -> Data { Data("Controlled native presentation bytes".utf8) }
    func decode(_ bytes: Data) -> NativeDataArchive { archive }
}
struct ExportControlledProtection: NativeBackupProtection {
    let artifactID = UUID()
    func seal(_ plaintext: Data) throws -> NativeProtectedBackup {
        try .init(
            artifactID: artifactID, bytes: plaintext, recoveryCode: .init(keyMaterial: Data(repeating: 7, count: 32)))
    }
    func open(_ artifact: Data, recoveryCode: NativeBackupRecoveryCode) -> NativeAuthenticatedBackup {
        .init(artifactID: artifactID, plaintext: artifact)
    }
}
enum ExportPresentationFailure: Error { case unavailable }

struct ExportControlledVerification: NativeDataDeliveryVerifying {
    var result: NativeDataDeliveryVerification = .matches
    func verify(bytes: Data, atURL url: URL) -> NativeDataDeliveryVerification { result }
}

struct ExportControlledCSV: NativeRecordCSVEncoding {
    func encode(_ archive: NativeDataArchive) -> Data { Data("Controlled record CSV projection".utf8) }
}

struct ExportEmptyConnectorProvenance: NativeConnectorProvenanceReading {
    let repository: ExportPresentationRepository
    func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance {
        let read = try await repository.read(spaceID: expectedBasis.spaceID)
        guard read.basis == expectedBasis else { throw DomainValidationError.conflict }
        return .init(basis: read.basis, connections: [], receipts: [])
    }
}

struct ExportEmptyOverviewStore: NativeOverviewStore {
    func read(scope: NativeOverviewScope) async throws -> NativeOverviewState { try .init(scope: scope) }
    func save(_ value: NativeOverviewState, expectedRevision: Revision) async throws -> NativeOverviewState {
        throw ExportPresentationFailure.unavailable
    }
}
