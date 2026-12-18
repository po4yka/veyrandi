import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCaptureFixture {
    let disk: NativeAnalysisDiskFixture
    let instant: Date
    let connectors: SwiftDataConnectorStore
    let service: NativeDataSnapshotService
    let registry: SwiftDataLocalDataRegistry
    let registryRead: NativeLocalRegistryRead
    let deliveryHistory: SwiftDataDeferredDeliveryStore
    let inputStores: NativeDataBookInputStores
    let preferenceSources: NativeDataSnapshotPreferenceSources
    let inputs: NativeDataRetainedInputs
    let preferences: NativeDataPersonalPreferences
    let auth: CaptureAuthenticationPreference
    var space: SpaceID { disk.request.run.metadata.spaceID }

    static func make() async throws -> Self {
        let disk = try await NativeAnalysisDiskFixture.make()
        let source = try await disk.repository.read(spaceID: disk.request.run.metadata.spaceID)
        let instant = Date()
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic capture owner")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: disk.directory, currentLedgerURL: disk.directory.appending(path: "ledger.sqlite"),
            currentSpaceID: source.basis.spaceID, owner: owner)
        let stores = try await makeBookStores(disk: disk, source: source, instant: instant)
        let (preferences, preferenceSources, auth) = try await makePreferences(disk: disk, source: source)
        let connectors = try SwiftDataConnectorStore(
            storeURL: disk.directory.appending(path: "connections.sqlite"),
            ledger: disk.repository, spaceID: source.basis.spaceID, options: .init(clock: Date.init))
        let snapshotSource = NativeDataSnapshotBookSource(
            spaceID: source.basis.spaceID, repository: disk.repository, connectors: connectors, inputs: stores)
        let deliveryHistory = SwiftDataDeferredDeliveryStore(
            rootURL: disk.directory, owner: owner,
            protection: CaptureUnavailableProtection())
        let service = NativeDataSnapshotService(
            registry: registry, source: { _ in snapshotSource }, preferences: preferenceSources,
            restoreIntents: registry, deliveryHistory: deliveryHistory)
        let inputs = try await NativeDataRetainedInputs(
            drafts: stores.entry.read(spaceID: source.basis.spaceID),
            analysis: stores.analysis.records(
                spaceID: source.basis.spaceID, principal: source.basis.principal, storeID: source.basis.storeID),
            commandReviews: stores.reviews.read(spaceID: source.basis.spaceID),
            planningDrafts: stores.planning.read(spaceID: source.basis.spaceID),
            local: .init(
                cancelledCommands: stores.local.cancellations.cancelledCommands(spaceID: source.basis.spaceID),
                overview: stores.local.overview.read(
                    scope: .init(ownerID: source.basis.principal, spaceID: source.basis.spaceID))))
        return try await .init(
            disk: disk, instant: instant, connectors: connectors, service: service, registry: registry,
            registryRead: registry.read(),
            deliveryHistory: deliveryHistory,
            inputStores: stores, preferenceSources: preferenceSources, inputs: inputs, preferences: preferences,
            auth: auth)
    }

    func dispose() {
        auth.removeSuite()
        try? FileManager.default.removeItem(at: disk.directory)
    }

    func makeService(
        entry: any NativeEntryDraftStore, authentication: @escaping @Sendable () async throws -> Bool
    ) -> NativeDataSnapshotService {
        let stores = inputStores
        let presentation = preferenceSources.presentation
        let source = NativeDataSnapshotBookSource(
            spaceID: space, repository: disk.repository, connectors: connectors,
            inputs: .init(
                entry: entry, planning: stores.planning, analysis: stores.analysis,
                reviews: stores.reviews, local: stores.local))
        return .init(
            registry: registry, source: { _ in source },
            preferences: .init(
                entry: preferenceSources.entry, currency: preferenceSources.currency,
                notifications: preferenceSources.notifications,
                presentation: .init(
                    appearance: presentation.appearance, interface: presentation.interface,
                    authenticationPreference: authentication)), restoreIntents: registry,
            deliveryHistory: deliveryHistory)
    }

    func restoredSource(_ descriptor: NativeLocalBook) throws -> NativeDataSnapshotBookSource {
        let owner = try LocalIdentity(id: registryRead.basis.principal, displayName: "Synthetic capture owner")
        let folder = descriptor.directoryURL(in: disk.directory)
        let repository = try SwiftDataLedgerRepository(
            storeURL: descriptor.ledgerURL(in: disk.directory), spaceID: descriptor.spaceID, localOwner: owner,
            clock: Date.init)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: folder.appending(path: "ledger-reviews.sqlite"), spaceID: descriptor.spaceID)
        return .init(
            spaceID: descriptor.spaceID, repository: repository,
            connectors: try SwiftDataConnectorStore(
                storeURL: folder.appending(path: "connections.sqlite"),
                ledger: repository, spaceID: descriptor.spaceID, options: .init(clock: Date.init)),
            inputs: .init(
                entry: try SwiftDataEntryDraftStore(
                    storeURL: folder.appending(path: "basis-entry-drafts.sqlite"), spaceID: descriptor.spaceID),
                planning: try SwiftDataPlanningDraftStore(
                    storeURL: folder.appending(path: "planning-drafts.sqlite"), spaceID: descriptor.spaceID),
                analysis: try SwiftDataAnalysisHistoryStore(
                    storeURL: folder.appending(path: "analysis-history.sqlite"), spaceID: descriptor.spaceID),
                reviews: reviews,
                local: .init(
                    cancellations: SwiftDataReviewedCommandExecutor(ledger: repository, reviews: reviews),
                    overview: try SwiftDataOverviewStore(storeURL: folder.appending(path: "overview.sqlite"))))
        )
    }

    private static func makeBookStores(
        disk: NativeAnalysisDiskFixture, source: FinancialEngineRead, instant: Date
    ) async throws -> NativeDataBookInputStores {
        let space = source.basis.spaceID
        let entry = try SwiftDataEntryDraftStore(
            storeURL: disk.directory.appending(path: "basis-entry-drafts.sqlite"), spaceID: space)
        var draft = NativeEntryDraft(spaceID: space, date: disk.request.cutoff, inputLocaleIdentifier: "ru_RU")
        draft.amountText = "12,"; draft.note = "Incomplete synthetic capture"
        try await entry.save(draft)
        let planning = try SwiftDataPlanningDraftStore(
            storeURL: disk.directory.appending(path: "planning-drafts.sqlite"), spaceID: space)
        var budget = NativeBudgetInput(
            spaceID: space, anchor: disk.request.cutoff, horizonEnd: try disk.request.cutoff.adding(days: 27))
        budget.cycle = .weeks(2); budget.rollover = .signed
        let raw = try NativePlanningDraft(
            content: .budget(budget, limitText: "12,", capText: "9,"), source: source,
            inputLocaleIdentifier: "ru_RU")
        _ = try await planning.save(raw, expectedRevision: .initial)
        let history = try SwiftDataAnalysisHistoryStore(
            storeURL: disk.directory.appending(path: "analysis-history.sqlite"), spaceID: space)
        let service = NativeAnalysisService(
            repository: disk.repository, model: CaptureBoundaryModel(), history: history, now: Date.init)
        let prepared = try await service.prepare(disk.request)
        _ = try await service.perform(prepared)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: disk.directory.appending(path: "ledger-reviews.sqlite"), spaceID: space)
        let pending = try makeReview(disk: disk, source: source, instant: instant, amount: "10")
        try await reviews.retain(pending)
        let cancelled = try makeReview(disk: disk, source: source, instant: instant, amount: "20")
        try await reviews.retain(cancelled)
        let executor = SwiftDataReviewedCommandExecutor(ledger: disk.repository, reviews: reviews)
        _ = try await executor.abandon(
            operationID: cancelled.operationID, payloadDigest: cancelled.command.identity.payloadDigest,
            expectedBasis: cancelled.basis, at: instant)
        return .init(
            entry: entry, planning: planning, analysis: history, reviews: reviews,
            local: .init(
                cancellations: executor,
                overview: try SwiftDataOverviewStore(storeURL: disk.directory.appending(path: "overview.sqlite"))))
    }

    private static func makeReview(
        disk: NativeAnalysisDiskFixture, source: FinancialEngineRead, instant: Date, amount: String
    ) throws -> NativeReviewedLedgerCommand {
        let unit = source.ledger.units[0]
        var draft = NativeEntryDraft(
            spaceID: source.basis.spaceID, date: disk.request.cutoff, inputLocaleIdentifier: "en_US")
        draft.source = .init(spaceID: source.basis.spaceID, id: unit.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money(amount, currency: .eur)), read: source,
            deviceID: UUID(), instant: instant)
        return try .init(command: prepared.command, source: source, preparedAt: instant)
    }

    private static func makePreferences(
        disk: NativeAnalysisDiskFixture, source: FinancialEngineRead
    ) async throws -> (
        NativeDataPersonalPreferences, NativeDataSnapshotPreferenceSources, CaptureAuthenticationPreference
    ) {
        let entry = try SwiftDataEntryDefaultsStore(storeURL: disk.directory.appending(path: "entry.sqlite"))
        _ = try await entry.save(
            .init(
                defaultUnits: [.init(spaceID: source.basis.spaceID, id: source.ledger.units[0].id)],
                dateMode: .lastUsed),
            expectedRevision: .initial)
        let currency = try SwiftDataCurrencyStore(storeURL: disk.directory.appending(path: "currency.sqlite"))
        _ = try await currency.chooseReportingCurrency(.usd, expectedRevision: .initial)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.1234"),
            provenance: .init(source: "Manual", date: disk.request.cutoff, manualOverride: true))
        _ = try await currency.retainManualRate(.init(basis: rate), expectedRevision: .init(1))
        let notifications = try SwiftDataNotificationStore(
            storeURL: disk.directory.appending(path: "notifications.sqlite"))
        _ = try await notifications.save(
            .init(dailyLoggingEnabled: true, time: .init(hour: 18, minute: 45), timeZoneID: "Europe/Paris"),
            expectedRevision: .initial)
        let appearance = try SwiftDataAppearanceStore(storeURL: disk.directory.appending(path: "appearance.sqlite"))
        _ = try await appearance.save(.init(mode: .dark, palette: .graphite), expectedRevision: .initial)
        let interface = try SwiftDataInterfaceStore(storeURL: disk.directory.appending(path: "interface.sqlite"))
        _ = try await interface.save(.init(language: .russian, regionCode: "GE"), expectedRevision: .initial)
        let auth = try CaptureAuthenticationPreference()
        let values = try await NativeDataPersonalPreferences(
            entry: entry.read(), currency: currency.read(), notifications: notifications.read(),
            presentation: .init(
                appearance: appearance.read(), interface: interface.read(), deviceAuthenticationEnabled: auth.read()))
        return (
            values,
            .init(
                entry: entry, currency: currency, notifications: notifications,
                presentation: .init(
                    appearance: appearance, interface: interface, authenticationPreference: { await auth.read() })),
            auth
        )
    }
}

actor CaptureAuthenticationPreference {
    nonisolated let suite = "NativeDataCaptureTests-\(UUID().uuidString)"
    private let defaults: UserDefaults
    init() throws {
        guard let defaults = UserDefaults(suiteName: suite) else {
            throw DomainValidationError.invalidState("test preference suite")
        }
        self.defaults = defaults
        defaults.set(true, forKey: "deviceAuthenticationEnabled")
    }
    private var captureReads = 0
    func read() -> Bool { defaults.bool(forKey: "deviceAuthenticationEnabled") }
    func changingRead() -> Bool {
        captureReads += 1
        defaults.set(captureReads > 1, forKey: "deviceAuthenticationEnabled")
        return read()
    }
    nonisolated func removeSuite() { UserDefaults.standard.removePersistentDomain(forName: suite) }
}

private actor CaptureBoundaryModel: NativeAnalysisModel {
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4096, runtime: "Controlled capture boundary"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
    }
}
