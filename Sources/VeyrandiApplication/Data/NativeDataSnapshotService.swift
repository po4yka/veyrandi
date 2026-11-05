public import Foundation
public import VeyrandiCore

public struct NativeDataBookInputStores: Sendable {
    public let entry: any NativeEntryDraftStore
    public let planning: any NativePlanningDraftStore
    public let analysis: any NativeAnalysisHistoryStore
    public let reviews: any NativeLedgerCommandReviewStore
    public let local: NativeDataLocalInputStores
    public init(
        entry: any NativeEntryDraftStore, planning: any NativePlanningDraftStore,
        analysis: any NativeAnalysisHistoryStore, reviews: any NativeLedgerCommandReviewStore,
        local: NativeDataLocalInputStores
    ) {
        self.entry = entry; self.planning = planning; self.analysis = analysis
        self.reviews = reviews; self.local = local
    }
}

public struct NativeDataSnapshotBookSource: Sendable {
    public let spaceID: SpaceID
    public let repository: any LedgerRepository
    public let inputs: NativeDataBookInputStores
    public let connectors: any NativeConnectorProvenanceReading
    public init(
        spaceID: SpaceID, repository: any LedgerRepository, connectors: any NativeConnectorProvenanceReading,
        inputs: NativeDataBookInputStores
    ) {
        self.spaceID = spaceID; self.repository = repository; self.inputs = inputs; self.connectors = connectors
    }
}

public struct NativeDataPresentationSources: Sendable {
    public let appearance: any NativeAppearanceStore
    public let interface: any NativeInterfaceStore
    public let authenticationPreference: @Sendable () async throws -> Bool
    public init(
        appearance: any NativeAppearanceStore, interface: any NativeInterfaceStore,
        authenticationPreference: @escaping @Sendable () async throws -> Bool
    ) {
        self.appearance = appearance; self.interface = interface
        self.authenticationPreference = authenticationPreference
    }
}

public struct NativeDataSnapshotPreferenceSources: Sendable {
    public let entry: any NativeEntryDefaultsStore
    public let currency: any NativeCurrencyStore
    public let notifications: any NativeNotificationStore
    public let presentation: NativeDataPresentationSources
    public init(
        entry: any NativeEntryDefaultsStore, currency: any NativeCurrencyStore,
        notifications: any NativeNotificationStore, presentation: NativeDataPresentationSources
    ) {
        self.entry = entry; self.currency = currency; self.notifications = notifications
        self.presentation = presentation
    }
}

/// Capture requires stable accepted reads; it does not promise a cross-file database transaction.
public struct NativeDataSnapshotService: Sendable {
    let registry: any NativeLocalDataRegistry
    let resolveSource: @Sendable (SpaceID) async throws -> NativeDataSnapshotBookSource
    let preferences: NativeDataSnapshotPreferenceSources
    let restoreIntents: any NativeLocalRestoreRecoveryStore
    let deliveryHistory: any NativeDataDeliveryHistoryReading
    /// The role rule for export. CloudKit cannot enforce it: a member still holds a local copy.
    let access: (any NativeSpaceAccessStore)?
    public init(
        registry: any NativeLocalDataRegistry,
        source: @escaping @Sendable (SpaceID) async throws -> NativeDataSnapshotBookSource,
        preferences: NativeDataSnapshotPreferenceSources, restoreIntents: any NativeLocalRestoreRecoveryStore,
        deliveryHistory: any NativeDataDeliveryHistoryReading, access: (any NativeSpaceAccessStore)? = nil
    ) {
        self.registry = registry; resolveSource = source; self.preferences = preferences
        self.restoreIntents = restoreIntents; self.deliveryHistory = deliveryHistory; self.access = access
    }
    /// Only an encrypted backup asks for attachment content. A readable file lists the attachments.
    public func capture(
        spaceIDs: [SpaceID], at instant: Date, format: NativeDataDeliveryFormat = .protectedBackup
    ) async throws -> NativeDataArchive {
        let attachmentContent = format == .protectedBackup
        try Task.checkCancellation()
        guard !spaceIDs.isEmpty, Set(spaceIDs).count == spaceIDs.count,
            instant.timeIntervalSinceReferenceDate.isFinite
        else { throw DomainValidationError.invalidValue("snapshot scope or time") }
        for spaceID in spaceIDs { try access?.require(.export, spaceID: spaceID, at: instant) }
        let current = try await registry.read()
        let pending = try await readProtectedRestores(spaceIDs: spaceIDs, registry: current)
        let history = try await deliveryHistory.history(spaceIDs: spaceIDs, registry: current)
        let personal = try await readPreferences()
        let books = try await readBooks(spaceIDs, registry: current, attachmentContent: attachmentContent)
        let verifiedBooks = try await readBooks(spaceIDs, registry: current, attachmentContent: attachmentContent)
        let verifiedPersonal = try await readPreferences()
        let verifiedPending = try await readProtectedRestores(spaceIDs: spaceIDs, registry: current)
        let verifiedHistory = try await deliveryHistory.history(spaceIDs: spaceIDs, registry: current)
        let verifiedRegistry = try await registry.read()
        try Task.checkCancellation()
        guard books == verifiedBooks, personal == verifiedPersonal, pending == verifiedPending,
            history == verifiedHistory,
            current == verifiedRegistry
        else {
            throw DomainValidationError.conflict
        }
        return try .init(
            capturedAt: instant, books: books, preferences: personal,
            evidence: .init(protectedRestores: pending, deliveryHistory: history))
    }
}
