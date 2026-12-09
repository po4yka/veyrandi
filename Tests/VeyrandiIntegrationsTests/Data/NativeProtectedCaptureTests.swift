import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeProtectedCaptureTests {
    @Test("Actual CryptoKit pending ciphertext survives complete capture and private readonly restoration")
    func actualProtectedInputSurvivesCaptureAndReexport() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        let intent = try await fixture.retain(registry)
        let authentication = try ProtectedCaptureAuthentication()
        defer { authentication.removeDomain() }
        let preferences = try await Self.preferences(fixture, authentication: authentication)
        let descriptor = try #require(fixture.review.registry.books.first)
        let source = try Self.source(fixture, book: descriptor)
        let deliveryHistory = SwiftDataDeferredDeliveryStore(
            rootURL: fixture.disk.root, owner: fixture.owner,
            protection: UnavailableCaptureKeyProtection())
        let service = NativeDataSnapshotService(
            registry: registry, source: { _ in source }, preferences: preferences, restoreIntents: registry,
            deliveryHistory: deliveryHistory)
        let captured = try await service.capture(spaceIDs: [descriptor.spaceID], at: Date())
        #expect(captured.protectedRestores == [.init(intent)])
        #expect(captured.preferences.presentation.deviceAuthenticationEnabled)
        let backup = try CryptoKitNativeBackupProtection().seal(NativeDataArchiveEncoder().encode(captured))
        let decrypted = try CryptoKitNativeBackupProtection().open(backup.bytes, recoveryCode: backup.recoveryCode)
        #expect(try NativeDataArchiveCodec.decode(decrypted.plaintext) == captured)
        #expect(decrypted.artifactID == backup.artifactID)
        let current = try await registry.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: captured, registry: current, authority: .selectedBook(fixture.source.basis),
            names: ["Actual protected readonly history"])
        _ = try await registry.restore(review, at: Date())
        let destination = try #require(review.destinations.first?.book)
        let restored = try Self.source(fixture, book: destination)
        let reexport = NativeDataSnapshotService(
            registry: registry, source: { _ in restored }, preferences: preferences, restoreIntents: registry,
            deliveryHistory: deliveryHistory)
        let next = try await reexport.capture(spaceIDs: [destination.spaceID], at: Date())
        #expect(next.protectedRestores.isEmpty)
        #expect(next.books.first?.importedSources.first?.protectedRestores == [.init(intent)])
        #expect(try await registry.pendingRestores() == [intent])
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(next)) == next)
    }

    private static func source(
        _ fixture: RestoreRestartFixture, book: NativeLocalBook
    ) throws -> NativeDataSnapshotBookSource {
        let folder = book.directoryURL(in: fixture.disk.root)
        let ledger = try SwiftDataLedgerRepository(
            storeURL: book.ledgerURL(in: fixture.disk.root), spaceID: book.spaceID, localOwner: fixture.owner,
            clock: Date.init)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: folder.appending(path: "ledger-reviews.sqlite"), spaceID: book.spaceID)
        return .init(
            spaceID: book.spaceID, repository: ledger,
            connectors: try SwiftDataConnectorStore(
                storeURL: folder.appending(path: "connections.sqlite"), ledger: ledger, spaceID: book.spaceID,
                options: .init(clock: Date.init)),
            inputs: .init(
                entry: try SwiftDataEntryDraftStore(
                    storeURL: folder.appending(path: "basis-entry-drafts.sqlite"), spaceID: book.spaceID),
                planning: try SwiftDataPlanningDraftStore(
                    storeURL: folder.appending(path: "planning-drafts.sqlite"), spaceID: book.spaceID),
                analysis: try SwiftDataAnalysisHistoryStore(
                    storeURL: folder.appending(path: "analysis-history.sqlite"), spaceID: book.spaceID),
                reviews: reviews,
                local: .init(
                    cancellations: SwiftDataReviewedCommandExecutor(ledger: ledger, reviews: reviews),
                    overview: try SwiftDataOverviewStore(storeURL: folder.appending(path: "overview.sqlite")))))
    }

    private static func preferences(
        _ fixture: RestoreRestartFixture, authentication: ProtectedCaptureAuthentication
    ) async throws -> NativeDataSnapshotPreferenceSources {
        let root = fixture.disk.root
        let entry = try SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "entry-defaults.sqlite"))
        _ = try await entry.save(.init(), expectedRevision: .initial)
        let currency = try SwiftDataCurrencyStore(storeURL: root.appending(path: "currency.sqlite"))
        _ = try await currency.chooseReportingCurrency(.eur, expectedRevision: .initial)
        let notifications = try SwiftDataNotificationStore(storeURL: root.appending(path: "notifications.sqlite"))
        _ = try await notifications.save(.fresh(), expectedRevision: .initial)
        let appearance = try SwiftDataAppearanceStore(storeURL: root.appending(path: "appearance.sqlite"))
        _ = try await appearance.save(.init(mode: .dark, palette: .graphite), expectedRevision: .initial)
        let interface = try SwiftDataInterfaceStore(storeURL: root.appending(path: "interface.sqlite"))
        _ = try await interface.save(.init(language: .russian, regionCode: "GE"), expectedRevision: .initial)
        return .init(
            entry: entry, currency: currency, notifications: notifications,
            presentation: .init(
                appearance: appearance, interface: interface,
                authenticationPreference: { await authentication.read() }))
    }
}

private actor ProtectedCaptureAuthentication {
    nonisolated let suite: String
    private let defaults: UserDefaults
    init() throws {
        let suite = "veyrandi.synthetic.protected-capture.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else {
            throw DomainValidationError.invalidState("synthetic preference suite")
        }
        self.suite = suite; self.defaults = defaults
        defaults.set(true, forKey: "device-authentication")
    }
    func read() -> Bool { defaults.bool(forKey: "device-authentication") }
    nonisolated func removeDomain() { UserDefaults.standard.removePersistentDomain(forName: suite) }
}

private struct UnavailableCaptureKeyProtection: NativeDataOperationalProtection {
    func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data {
        throw NativeDataOperationalProtectionError.unavailable
    }
    func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data {
        throw NativeDataOperationalProtectionError.unavailable
    }
    func removeKey(context: NativeDataOperationalContext) async throws {
        throw NativeDataOperationalProtectionError.unavailable
    }
}
