public import Foundation
public import VeyrandiCore

/// Person preferences remain evidence during restore. They never grant platform or provider authority.
public struct NativeDataPresentation: Hashable, Sendable {
    public let appearance: NativeAppearancePreferences
    public let interface: NativeInterfacePreferences
    public let deviceAuthenticationEnabled: Bool
    public init(
        appearance: NativeAppearancePreferences, interface: NativeInterfacePreferences,
        deviceAuthenticationEnabled: Bool
    ) {
        self.appearance = appearance
        self.interface = interface
        self.deviceAuthenticationEnabled = deviceAuthenticationEnabled
    }
}

public struct NativeDataPersonalPreferences: Hashable, Sendable {
    public let entry: NativeEntryDefaults
    public let currency: NativeCurrencyPreferences
    public let notifications: NativeNotificationPreferences
    public let presentation: NativeDataPresentation
    public init(
        entry: NativeEntryDefaults, currency: NativeCurrencyPreferences,
        notifications: NativeNotificationPreferences, presentation: NativeDataPresentation
    ) {
        self.entry = entry
        self.currency = currency
        self.notifications = notifications
        self.presentation = presentation
    }
}

/// Original pending input and completed analysis facts retain their source scope and consent provenance.
public struct NativeDataRetainedInputs: Hashable, Sendable {
    public let drafts: [NativeEntryDraft]
    public let analysis: [NativeAnalysisRecord]
    public let commandReviews: [NativeReviewedLedgerCommand]
    public let planningDrafts: [NativePlanningDraft]
    public let cancelledCommands: [NativeCancelledLedgerCommand]
    public init(
        drafts: [NativeEntryDraft], analysis: [NativeAnalysisRecord], commandReviews: [NativeReviewedLedgerCommand],
        planningDrafts: [NativePlanningDraft], local: NativeDataLocalInputs
    ) {
        self.drafts = drafts
        self.analysis = analysis
        self.commandReviews = commandReviews
        self.planningDrafts = planningDrafts; self.cancelledCommands = local.cancelledCommands
        self.overview = local.overview
        self.purchases = local.purchases
        self.life = local.life
    }
    public let overview: NativeOverviewState
    public let purchases: NativePurchaseBook
    public let life: NativeLifeBook

    func require(source: FinancialEngineRead) throws {
        try overview.scope.require(source)
        try life.validate()
        guard Set(drafts.map(\.id)).count == drafts.count,
            Set(analysis.map { $0.prepared.request.run.id }).count == analysis.count,
            Set(commandReviews.map(\.operationID)).count == commandReviews.count,
            Set(planningDrafts.map(\.id)).count == planningDrafts.count,
            Set(cancelledCommands.map(\.operationID)).count == cancelledCommands.count
        else { throw DomainValidationError.duplicateIdentity }
        guard drafts.allSatisfy({ $0.spaceID == source.basis.spaceID }),
            analysis.allSatisfy({
                $0.prepared.source.spaceID == source.basis.spaceID
                    && $0.prepared.source.principal == source.basis.principal
                    && $0.prepared.source.storeID == source.basis.storeID
            })
        else { throw DomainValidationError.scopeMismatch }
        for draft in drafts {
            try Self.requireDraft(draft, source: source)
        }
        for record in analysis {
            try record.validate()
            try Self.requireHistoricalBasis(record.prepared.source, source: source)
        }
        for draft in planningDrafts { try Self.requireHistoricalBasis(draft.sourceBasis, source: source) }
        for cancellation in cancelledCommands { try Self.requireHistoricalBasis(cancellation.basis, source: source) }
        for review in commandReviews {
            guard review.basis.spaceID == source.basis.spaceID,
                review.basis.principal == source.basis.principal, review.basis.storeID == source.basis.storeID,
                review.basis.accessRevision.generation <= source.basis.accessRevision.generation,
                review.basis.storeGeneration <= source.basis.storeGeneration
            else { throw DomainValidationError.scopeMismatch }
        }
    }

    private static func requireHistoricalBasis(_ basis: CalculationReadBasis, source: FinancialEngineRead) throws {
        guard basis.spaceID == source.basis.spaceID, basis.storeID == source.basis.storeID,
            basis.principal == source.basis.principal, basis.storeGeneration <= source.basis.storeGeneration,
            basis.accessRevision.generation <= source.basis.accessRevision.generation
        else { throw DomainValidationError.scopeMismatch }
    }

    private static func requireDraft(_ draft: NativeEntryDraft, source: FinancialEngineRead) throws {
        let space = source.basis.spaceID
        try draft.source?.require(spaceID: space)
        try draft.destination?.require(spaceID: space)
        try draft.category?.require(spaceID: space)
        try draft.original?.metadata.require(spaceID: space)
        try draft.repeatedEvent?.metadata.require(spaceID: space)
        try draft.namedTemplate?.metadata.require(spaceID: space)
        try draft.counterparty?.require(spaceID: space)
        for tag in draft.tags { try tag.require(spaceID: space) }
        for unit in draft.originalUnits { try unit.metadata.require(spaceID: space) }
        if let prepared = draft.prepared {
            try prepared.require(spaceID: space, operationID: draft.operationID)
            guard prepared.basis.storeID == source.basis.storeID,
                prepared.basis.principal == source.basis.principal,
                prepared.basis.accessRevision.generation <= source.basis.accessRevision.generation,
                prepared.basis.storeGeneration <= source.basis.storeGeneration
            else {
                throw DomainValidationError.conflict
            }
        }
    }

}

public struct NativeDataSourceEvidence: Hashable, Sendable {
    public let protectedRestores: [NativePendingRestoreEvidence]
    public let deliveryHistory: [NativeDataDeliveryHistory]
    public init(protectedRestores: [NativePendingRestoreEvidence], deliveryHistory: [NativeDataDeliveryHistory]) {
        self.protectedRestores = protectedRestores; self.deliveryHistory = deliveryHistory
    }
}

/// Immutable imported provenance has no recursive execution store and no destination authorization.
public struct NativeDataOriginalSource: Hashable, Sendable {
    public let archiveID: UUID
    public let capturedAt: Date
    public let source: FinancialEngineRead
    public let inputs: NativeDataRetainedInputs
    public let connectors: NativeConnectorProvenance
    public let connectorBindings: [NativeDataConnectorBinding]
    public let preferences: NativeDataPersonalPreferences
    public let protectedRestores: [NativePendingRestoreEvidence]
    public let deliveryHistory: [NativeDataDeliveryHistory]
    public init(
        context: NativeDataOriginalSourceContext, book: NativeDataBookSnapshot,
        preferences: NativeDataPersonalPreferences, evidence: NativeDataSourceEvidence
    ) throws {
        guard context.capturedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("archive capture time")
        }
        try book.inputs.require(source: book.source)
        try evidence.requireOriginalDelivery(source: book.source)
        self.archiveID = context.archiveID
        self.capturedAt = context.capturedAt
        self.connectorBindings = context.connectorBindings
        self.source = book.source
        self.inputs = book.inputs
        self.connectors = book.connectors
        self.preferences = preferences
        self.protectedRestores = evidence.protectedRestores
        self.deliveryHistory = evidence.deliveryHistory
    }
}

public struct NativeDataBookSnapshot: Hashable, Sendable {
    public let source: FinancialEngineRead
    public let inputs: NativeDataRetainedInputs
    public let connectors: NativeConnectorProvenance
    public let importedSources: [NativeDataOriginalSource]
    /// Current attachments only. Imported source history never copies their content.
    public let attachments: [NativeArchivedAttachment]
    public init(
        source: FinancialEngineRead, connectors: NativeConnectorProvenance, inputs: NativeDataRetainedInputs,
        importedSources: [NativeDataOriginalSource] = [], attachments: [NativeArchivedAttachment] = []
    ) throws {
        try inputs.require(source: source)
        try Self.requireAttachments(attachments, source: source)
        try connectors.requireValid(source: source)
        for original in importedSources { try original.requireConnectorDestinations(in: source) }
        guard Set(importedSources.map(\.archiveID)).count == importedSources.count else {
            throw DomainValidationError.duplicateIdentity
        }
        self.source = source
        self.inputs = inputs
        self.connectors = connectors
        self.importedSources = importedSources
        self.attachments = attachments
    }
}

/// A current-format snapshot of persisted native facts. Runtime authorization and credentials are excluded.
public struct NativeDataArchive: Hashable, Sendable {
    public let id: UUID
    public let capturedAt: Date
    public let books: [NativeDataBookSnapshot]
    public let preferences: NativeDataPersonalPreferences
    public let protectedRestores: [NativePendingRestoreEvidence]
    public let deliveryHistory: [NativeDataDeliveryHistory]
    public init(
        id: UUID = UUID(), capturedAt: Date, books: [NativeDataBookSnapshot],
        preferences: NativeDataPersonalPreferences, evidence: NativeDataSourceEvidence
    ) throws {
        guard capturedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("archive capture time")
        }
        self.id = id
        self.capturedAt = capturedAt
        guard !books.isEmpty, Set(books.map { $0.source.basis.spaceID }).count == books.count,
            Set(books.map { $0.source.basis.storeID }).count == books.count
        else { throw DomainValidationError.invalidValue("archive book scope") }
        try evidence.requireDelivery(books: books)
        self.books = books
        self.preferences = preferences
        self.protectedRestores = evidence.protectedRestores
        self.deliveryHistory = evidence.deliveryHistory
    }

    public func originalSources() throws -> [NativeDataOriginalSource] {
        try books.map { book in
            try .init(
                context: .init(archiveID: id, capturedAt: capturedAt, connectorBindings: []),
                book: book, preferences: preferences,
                evidence: .init(
                    protectedRestores: protectedRestores.filter {
                        $0.sourceSpaceID == nil || $0.sourceSpaceID == book.source.basis.spaceID
                    },
                    deliveryHistory: deliveryHistory.filter {
                        $0.facts.contains(where: { $0.basis.spaceID == book.source.basis.spaceID })
                    }))
        }
    }
}
